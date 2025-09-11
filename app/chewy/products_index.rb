# frozen_string_literal: true

class ProductsIndex < Chewy::Index
  settings index: { refresh_interval: '5m' }, analysis: {
    analyzer: {
      content: {
        "tokenizer": 'vi_tokenizer',
        "char_filter":  ['html_strip'],
        "filter": %w(
          lowercase
          asciifolding
          stop
        ),
      },

      # edge_ngram: {
      #   tokenizer: 'vi_tokenizer',
      #   filter: %w(lowercase asciifolding cjk_width),
      # },
    },

    # tokenizer: {
    #   edge_ngram: {
    #     type: 'edge_ngram',
    #     min_gram: 1,
    #     max_gram: 15,
    #   },
    # },
  }

  index_scope ::Product.all, delete_if: ->(product) { product.destroyed? }
  root date_detection: false do
    field :id, type: 'long'
    field :title, type: 'text', analyzer: 'content' do
      field :content, type: 'text', analyzer: 'content', search_analyzer: 'content'
    end
    field :brand_id, type: 'long'
    field :page_id, type: 'long'
    field :product_category_id, type: 'long'

    field :rating, type: 'long'
    field :sold, type: 'long'
    field :rating_count, type: 'long'
    field :visibility, type: 'text'
    field :is_active, type: 'text'
    field :min_price, type: 'long', value: ->(product) { product.product_variants.pluck(:price).min }
    field :max_price, type: 'long', value: ->(product) { product.product_variants.pluck(:price).max }
    field :province_id, type: 'long', value: ->(product) { product.page&.province_id }
    field :created_at, type: 'date'
  end
end
