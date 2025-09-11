# frozen_string_literal: true

class ProductKeywordsIndex < Chewy::Index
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

  index_scope ::ProductKeyword.all, delete_if: ->(keyword) { keyword.destroyed? }
  root date_detection: false do
    field :id, type: 'long'
    field :name, type: 'text', analyzer: 'content' do
      field :content, type: 'text', analyzer: 'content', search_analyzer: 'content'
    end
    field :score, type: 'long'
    field :product_category_id, type: 'long'
  end
end
