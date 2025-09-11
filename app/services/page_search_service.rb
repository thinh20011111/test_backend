# frozen_string_literal: true
include CacheConcern
class PageSearchService < BaseService
  attr_reader :query, :limit, :offset, :options, :account

  def call(query, account = nil, options = {})
    @query   = query&.strip&.gsub(/\A#/, '')
    @offset  = options.delete(:offset).to_i
    @limit   = options.delete(:limit).to_i
    @options = options
    @account = account
    @place_live = options[:place_live]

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
      must_clauses << if @query.length < 3
                        { wildcard: { "title": "#{@query}*" } }
                      else
                        { multi_match: { query: @query, fields: %w(title.autocomplete username.keyword), type: 'phrase', operator: 'or' } }
                      end
    end

    if account
      return [] if options[:page_ids] && page_ids.empty?
      # must_clauses << { range: { age_restrictions: { gt: account.age } } }
      if options[:category_ids]
        must_clauses << { terms: { category_ids: options[:category_ids] } }
      end

      if options[:location]
        must_clauses << { exists: { "field": 'location' } }
      end

      if options[:page_type]
        must_clauses << { term: { page_type: options[:page_type] } }
      end

      if options[:page_purpose]
        must_clauses << { term: { page_purpose: options[:page_purpose] } }
      end

      if options[:suggest_query] && @query.nil?
        should_clauses << { match: { title: { query: options[:suggest_query], boost: 2 } } }
      end

      if options[:page_ids]
        must_clauses << { terms: { id: page_ids } }
      elsif page_ids.any?
        should_clauses << { terms: { id: page_ids, boost: 2 } }
        should_clauses << { exists: { field: :location, boost: 1 } }
      end
    end
    must_not_clauses = [{ terms: { id: block_ids + blocked_page_ids } }]

    query     = { bool: { must: must_clauses, must_not: must_not_clauses, should: should_clauses } }

    functions = [reputation_score_function, statuses_score_function, time_distance_function]
    functions << location_distance_function if account[:location] && valid_location?(account[:location]) && @place_live.location && valid_location?(@place_live.location)

    records = PagesIndex.query(function_score: { query: query, functions: functions, boost_mode: 'sum', score_mode: 'avg' })
                        .collapse(field: 'title.keyword')
                        .limit(limit)
                        .offset(offset)
                        .objects
                        .compact

    includes = [:page_categories, :avatar_attachment, avatar_media: [:frame]]
    cache_collection(records, Page, includes)
  rescue Faraday::ConnectionFailed, Parslet::ParseFailed
    nil
  end

  def from_database
    Page.search_for(@query, @limit, @offset, @options)
  end

  def reputation_score_function
    {
      script_score: {
        script: {
          source: "(doc['like_count'].value + 0.0) / (doc['like_count'].value + doc['statuses_count'].value + 1)",
        },
      },
    }
  end

  def statuses_score_function
    {
      field_value_factor: {
        field: 'like_count',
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

  def location_distance_function
    location = @place_live.present? && @place_live.location.present? ? @place_live.location : account[:location]
    {
      gauss: {
        location: {
          origin: location,
          scale: '160km',
        },
      },
    }
  end

  def valid_location?(location)
    location.is_a?(Hash) && location[:lat].is_a?(Numeric) && location[:lon].is_a?(Numeric)
  end
  # def parse_wkt(location)
  #   point = RGeo::Geographic.spherical_factory(srid: 4326).parse_wkt(location.to_s)
  #   {
  #     'lat': point.latitude,
  #     'lon': point.longitude,
  #   }
  # end

  def page_ids
    account.page_likes.pluck(:page_id)
  end

  def block_ids
    PageBlock.where(account_id: account.id).pluck(:page_id)
  end

  def blocked_page_ids
    BlockPage.where(account_id: account.id).pluck(:page_id)
  end
end
