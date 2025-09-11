# frozen_string_literal: true
include CacheConcern
class StatusSearchService < BaseService
  attr_reader :query, :limit, :offset, :options, :account

  def call(query, options = {})
    @query   = query&.strip&.gsub(/\A#/, '')
    @offset  = options.delete(:offset).to_i
    @limit   = options.delete(:limit).to_i
    @options = options
    @account = options[:account]

    results = []
    results = from_elasticsearch if Chewy.enabled?
    results
  end

  private

  def from_elasticsearch
    must_clauses = if query
                     [{ multi_match: { query: @query, fields: ['text', 'text.stemmed'], "fuzziness": 'AUTO' } }]
                   else
                     []
                   end

    must_clauses << {
      bool: {
        should: [
          { terms: { group_id: private_group_ids } }, # Bài viết mà bạn tham gia
          { bool: {
            must: [
              { term: { 'private_group': false } }, # Bài viết trong nhóm public
            ],
          } },
        ],
        minimum_should_match: 1, # Ít nhất một điều kiện trong should phải được thoả mãn
      },
    }

    must_clauses << if options[:visibility]
                      { terms: { visibility: options[:visibility] } }
                    else
                      { terms: { visibility: [:public] } }
                    end
    must_clauses << { terms: { processing: [:done] } }
    must_not_clauses = [{ terms: { account_id: block_ids } }]

    should_clauses = []

    must_not_clauses << { exists: { field: 'in_reply_to_id' } }

    must_not_clauses << { match: { post_category_id: 1 } }

    must_not_clauses << { terms: { page_id: page_block_ids + inactive_page_ids } }

    must_not_clauses << { terms: { group_id: inactive_group_ids } }

    if options[:created_by]
      must_clauses << { terms: { account_id: options[:created_by] } }
    end

    if options[:page_id]
      must_clauses << { term: { page_id: options[:page_id] } }
    end

    if options[:group_id]
      must_clauses << { term: { group_id: options[:group_id] } }
    end

    if @options[:max_id].present? && @options[:min_id].present?
      range      = {}
      range[:gt] = @options[:min_id] if @options[:min_id].present?
      range[:lt] = @options[:max_id] if @options[:max_id].present?

      must_clauses << { range: { id: range } }
    end

    if @options[:friend_ids]
      must_clauses << { term: { account_id: @options[:friend_ids] } }
    end

    if @options[:searchable_by]
      must_clauses << { match: { account_id: @options[:searchable_by] } }
      must_not_clauses << { exists: { field: 'page_id' } }
      must_not_clauses << { exists: { field: 'page_owner_id' } }
    end

    if @options[:status_type]
      must_clauses << { match: { post_type: @options[:status_type] } }
    end

    if @options[:created_year]
      year = @options[:created_year].to_i
      start_date = Time.new(year, 1, 1).beginning_of_year
      end_date = Time.new(year, 1, 1).end_of_year
      range = {
        gte: Mastodon::Snowflake.id_at(start_date.to_i),
        lte: Mastodon::Snowflake.id_at(end_date.to_i),
      }
      must_clauses << { range: { backdated_timestamp: range } }
    end

    if @options[:in_group]
      must_clauses << { exists: { field: 'group_id' } }
    end

    query = { bool: { must: must_clauses, must_not: must_not_clauses, should: should_clauses } }

    results = if @options[:sort_by].present? && @options[:sort_by] == 'most_recent'
                StatusesIndex.query(function_score: { query: query, boost_mode: 'multiply', score_mode: 'avg' })
                             .order({ id: { order: 'desc' } })
                             .limit(limit)
                             .offset(offset)
                             .objects
                             .compact
              else
                StatusesIndex.query(function_score: { query: query, boost_mode: 'multiply', score_mode: 'avg' })
                             .limit(limit)
                             .offset(offset)
                             .objects
                             .compact
              end

    cache_collection(results, Status)
  rescue Faraday::ConnectionFailed, Parslet::ParseFailed
    nil
  end

  def from_database
    Status.search_for(@query, @limit, @offset, @options)
  end

  def parsed_query
    SearchQueryTransformer.new.apply(SearchQueryParser.new.parse(@query))
  end

  def relations_map_for_account(account, account_ids, domains)
    {
      blocking: Account.blocking_map(account_ids, account.id),
      blocked_by: Account.blocked_by_map(account_ids, account.id),
      muting: Account.muting_map(account_ids, account.id),
      following: Account.following_map(account_ids, account.id),
      domain_blocking_by_domain: Account.domain_blocking_map_by_domain(domains, account.id),
    }
  end

  def block_ids
    @block_ids ||= account.excluded_from_timeline_account_ids + Account.suspended.pluck(:id)
  end

  def page_block_ids
    account.excluded_from_timeline_page_ids
  end

  def inactive_page_ids
    Page.where(status: [:wait_close, :locked, :closed]).pluck(:id)
  end

  def inactive_group_ids
    Group.where(status: [:locked]).pluck(:id)
  end

  def private_group_ids
    account.groups.where(is_private: true).limit(200).pluck(:id)
  end
end
