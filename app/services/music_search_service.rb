# frozen_string_literal: true
include CacheConcern
class MusicSearchService < BaseService
  attr_reader :query, :limit, :offset, :options, :account

  def call(query, account = nil, options = {})
    @query   = query&.strip&.gsub(/\A#/, '')
    @offset  = options.delete(:offset).to_i
    @limit   = options.delete(:limit).to_i
    @options = options
    @account = account
    results = []
    results = from_elasticsearch if Chewy.enabled?

    results
  end

  private

  def from_elasticsearch
    must_clauses = if query
                     [{ multi_match: { query: @query, fields: %w(name.content), type: 'phrase', operator: 'or' } }]
                   else
                     []
                   end
    should_clauses = []
    must_not_clauses = [{ terms: { status: %w(rejected pending) } }]
    must_not_clauses << { terms: { page_owner_id: @account.excluded_from_timeline_page_ids } }
    query     = { bool: { must: must_clauses, must_not: must_not_clauses, should: should_clauses } }
    functions = [views_count_function, time_distance_function]

    records = MusicsIndex.query(function_score: { query: query, functions: functions, boost_mode: 'multiply', score_mode: 'avg' })
                         .limit(limit)
                         .offset(offset)
                         .objects
                         .compact
   
    includes = [:media, :banner, page_owner: [:avatar_media]]
    cache_collection(records, Music, includes)
  rescue Faraday::ConnectionFailed, Parslet::ParseFailed
    nil
  end


  def views_count_function
    {
      field_value_factor: {
        field: 'views_count',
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
end
