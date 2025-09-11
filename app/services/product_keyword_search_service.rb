# frozen_string_literal: true

class ProductKeywordSearchService < BaseService
  attr_reader :query, :limit, :options

  def call(query, limit,  options = {})
    @query   = query&.strip&.gsub(/\A#/, '')
    @limit   = limit
    @options  = options
    results = []
    results = from_elasticsearch if Chewy.enabled?

    results
  end

  private

  def from_elasticsearch
    must_clauses = if query
                     [
                       { multi_match: { query: @query, fields: %w(name) } },
                     ]
                   else
                     []
                   end
    should_clauses = []
    must_not_clauses = []
    if @options[:has_category]
      must_clauses << { exists: { field: :product_category_id} }
    end

    query     = { bool: { must: must_clauses, must_not: must_not_clauses, should: should_clauses } }

    functions = [statuses_score_function]

    records = ProductKeywordsIndex.query(function_score: { query: query, functions: functions, boost_mode: 'multiply', score_mode: 'avg' })
                                  .limit(limit)
                                  .objects
                                  .compact

    records
  rescue Faraday::ConnectionFailed, Parslet::ParseFailed
    nil
  end

  def statuses_score_function
    {
      field_value_factor: {
        field: 'score',
        modifier: 'log2p',
        missing: 0,
      },
    }
  end
end
