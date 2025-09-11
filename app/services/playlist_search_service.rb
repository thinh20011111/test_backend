# frozen_string_literal: true
include CacheConcern
class PlaylistSearchService < BaseService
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
    must_clauses = if query
                     [
                       { multi_match: { query: @query, fields: %w(name.autocomplete), type: 'phrase', operator: 'or' } },
                       { term: { status: 'approved' } }
                     ]
                   else
                     [{ term: { status: 'approved' } }]
                   end
    should_clauses = []
    must_not_clauses = [{ terms: { page_owner_id: @account.excluded_from_timeline_page_ids } }]
    query     = { bool: { must: must_clauses, must_not: must_not_clauses, should: should_clauses } }
    functions = [views_count_function, time_distance_function]

    records = PlaylistsIndex.query(function_score: { query: query, functions: functions, boost_mode: 'sum', score_mode: 'avg' })
                            .limit(limit)
                            .offset(offset)
                            .objects
                            .compact
    includes = [:music_category, :banner, account: [:avatar_media], page_owner: [:avatar_media]]

    cache_collection(records, Playlist, includes)
  rescue Faraday::ConnectionFailed, Parslet::ParseFailed
    nil
  end

  def from_database
    Group.search_for(@query, @limit, @offset, @options)
  end

  def views_count_function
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
        updated_at: {
          scale: '30d',
          offset: '30d',
          decay: 0.3,
        },
      },
    }
  end

  def group_ids
    account.group_accounts.pluck(:group_id)
  end

  def block_ids
    account.group_removed_accounts.pluck(:group_id)
  end
end
