# frozen_string_literal: true
include CacheConcern
class GroupSearchService < BaseService
  attr_reader :query, :limit, :offset, :options, :account

  def call(query, account = nil, options = {})
    @query   = query&.strip&.gsub(/\A#/, '')
    @offset  = options.delete(:offset).to_i
    @limit   = options.delete(:limit).to_i
    @options = options
    @account = account
    results = []
    results = from_elasticsearch if Chewy.enabled?
    # if query && results.blank?
    #   results = from_database
    # end

    results
  end

  private

  def from_elasticsearch
    must_clauses = []
    should_clauses = []

    if query
      if @query.length < 3
        must_clauses << { wildcard: { "title": "#{@query}*" } }
      else
        must_clauses << { multi_match: { query: @query, fields: %w(title.content), type: 'phrase', operator: 'or' } }
      end
    end

    if account
      return [] if options[:group_ids] && group_ids.empty?
      if options[:group_ids]
        must_clauses << { terms: { id: group_ids } }
      elsif group_ids.any?
        should_clauses << { terms: { id: group_ids, boost: 2 } }
      end
    end

    if options[:public_group]
      must_clauses << { term: { is_private: false } }
    end

    if options[:your_group]
      must_clauses << { terms: { id: group_ids } }
    end

    must_clauses << {
      bool: {
        should: [
          { terms: { id: visible_group_ids } },  # 200 nhóm bí mật bạn tham gia
          { term: { is_visible: true } }
        ],
        minimum_should_match: 1  # Ít nhất một điều kiện trong should phải được thoả mãn
      }
    }

    must_not_clauses = [{ terms: { id: block_ids } }]

    query     = { bool: { must: must_clauses, must_not: must_not_clauses, should: should_clauses } }
    functions = [reputation_score_function, statuses_score_function, time_distance_function]

    records = GroupsIndex.query(function_score: { query: query, functions: functions, boost_mode: 'sum', score_mode: 'avg' })
                         .limit(limit)
                         .offset(offset)
                         .objects
                         .compact
   
    includes= [:banner]
    cache_collection(records, Group, includes)
  rescue Faraday::ConnectionFailed, Parslet::ParseFailed
    nil
  end

  def from_database
    Group.search_for(@query, @limit, @offset, @options)
  end

  def reputation_score_function
    {
      script_score: {
        script: {
          source: "if (doc['statuses_count'].size() != 0 && doc['member_count'].size() != 0) { (doc['statuses_count'].value + 0.0) / (doc['statuses_count'].value + doc['member_count'].value + 1) } else { 0 }",
        },
      },
    }
  end

  def statuses_score_function
    {
      field_value_factor: {
        field: 'statuses_count',
        modifier: 'log2p',
        missing: 0,
      },
    }
  end

  def time_distance_function
    {
      gauss: {
        last_status_at: {
          scale: '30d',
          offset: '30d',
          decay: 0.3,
        },
      },
    }
  end

  def visible_group_ids
    account.groups.where(is_visible: false).limit(200).pluck(:id)
  end

  def group_ids
    account.groups.limit(6000).pluck(:id)
  end

  def block_ids
    account.group_removed_accounts.pluck(:group_id)
  end
end
