# frozen_string_literal: true

class ProductSearchService < BaseService
  attr_reader :query, :category, :limit, :offset, :options, :account

  def call(query, account, limit, options = {})
    @query    = query&.strip&.gsub(/\A#/, '')
    @account  = account
    @options  = options
    @limit    = limit.to_i
    @offset   = options[:offset].to_i
    @resolve  = options[:resolve] || false

    results = []
    results = from_elasticsearch if Chewy.enabled?
    # if query && results.blank?
    #   results = from_database
    # end

    results
  end

  private

  def from_elasticsearch
    should_clauses = []
    must_clauses = []
    if @query
      must_clauses << if @query.length < 2
                        { wildcard: { "title": "#{@query}*" } }
                      else
                        { multi_match: { query: @query, fields: %w(title.edge_ngram title) } }
                      end
    end
    if options['product_category_id']
      product_category_child_id = ProductCategory.select(:id).where("? = ANY(parent_tree) and has_children = ?", options['product_category_id'], false).pluck(:id)

      product_category_child_id << options['product_category_id'].to_i

      must_clauses << { terms: { product_category_id: product_category_child_id } } 
    end
    query = {
      bool: {
        must: must_clauses,
        should: should_clauses,
        filter: [
          {
            term: { visibility: 'public' },
          },
          {
            term: { is_active: true },
          },
        ],
      },
    }

    if options[:brand_id].present?
      query[:bool][:filter] << { term: { brand_id: options[:brand_id] } }
    elsif options[:min_price].present? && options[:max_price].blank?
      query[:bool][:filter] << { range: { min_price: { gte: options[:min_price] } } }
    elsif options[:max_price].present? && options[:min_price].blank?
      query[:bool][:filter] << { range: { max_price: { lte: options[:max_price] } } }
    elsif options[:min_price].present? && options[:max_price].present?
      query[:bool][:filter] << { range: { min_price: { gte: options[:min_price] } } }
      query[:bool][:filter] << { range: { max_price: { lte: options[:max_price] } } }
    elsif options[:province_id].present?
      query[:bool][:filter] << { terms: { province_id: options[:province_id] } }
    end

    functions = [reputation_score_function, rating_score_function, sold_score_function]

    if options[:sort_by].present?
      sort_mappings = {
        'top_sales' => { sold: { order: 'desc' } },
        'latest' => { created_at: { order: 'desc' } },
        'low_to_high' => { min_price: { order: 'asc' } },
        'high_to_low' => { max_price: { order: 'desc' } },
      }

      sort_options = sort_mappings[options[:sort_by]]

      if sort_options
        records = ProductsIndex.query(query)
                               .order(sort_options)
                               .limit(limit)
                               .offset(offset)
                               .objects
                               .compact

      end
    else
      records = ProductsIndex.query(function_score: { query: query, functions: functions, boost_mode: 'multiply', score_mode: 'avg' })
                             .limit(limit)
                             .offset(offset)
                             .objects
                             .compact
    end

    ActiveRecord::Associations::Preloader.new(
      records: records,
      associations: [:product_image_attachments, :product_variants, :product_options, :product_category, :product_images, :account, :page]
    ).call

    records
  rescue Faraday::ConnectionFailed, Parslet::ParseFailed
    nil
  end

  def from_database
    Product.search_for(@query, @limit, @offset, @options)
  end

  def reputation_score_function
    {
      script_score: {
        script: {
          source: "(doc['rating'].value)",
        },
      },
    }
  end

  def rating_score_function
    {
      field_value_factor: {
        field: 'rating',
        modifier: 'log2p',
      },
    }
  end

  def sold_score_function
    {
      field_value_factor: {
        field: 'sold',
        modifier: 'log2p',
      },
    }
  end
end
