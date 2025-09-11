# frozen_string_literal: true

class PagesIndex < Chewy::Index
  settings index: { refresh_interval: '5m' }, analysis: {
    analyzer: {
      content: {
        tokenizer: 'standard',
        char_filter: ['html_strip'],
        filter: %w(
          lowercase
          asciifolding
          vietnamese_stop
        ),
      },
      edge_ngram_analyzer: {
        tokenizer: 'edge_ngram_tokenizer',
        filter: %w(lowercase asciifolding),
      },
    },
    filter: {
      vietnamese_stop: {
        type: 'stop',
        stopwords: '_vietnamese_',
      },
    },
    tokenizer: {
      edge_ngram_tokenizer: {
        type: 'edge_ngram',
        min_gram: 1,
        max_gram: 15,
        token_chars: %w(letter digit),
      },
    },
  }

  index_scope ::Page.publish.where(status: [:active, :pending]), delete_if: ->(page) { page.destroyed? || !page.is_published || %w(wait_close closed locked).include?(page.status) }

  root date_detection: false do
    field :id, type: 'long'
    field :title, type: 'text', analyzer: 'content' do
      field :content, type: 'text', analyzer: 'content', search_analyzer: 'content'
      field :keyword, type: 'keyword'
      field :autocomplete, type: 'text', analyzer: 'edge_ngram_analyzer', search_analyzer: 'edge_ngram_analyzer'
    end

    field :username, type: 'text', analyzer: 'content' do
      field :content, type: 'text', analyzer: 'content', search_analyzer: 'content'
      field :keyword, type: 'keyword'
      field :autocomplete, type: 'text', analyzer: 'edge_ngram_analyzer', search_analyzer: 'edge_ngram_analyzer'
    end

    field :review_count, type: 'long'
    field :like_count, type: 'long'
    field :follow_count, type: 'long'
    field :rating, type: 'long'
    field :statuses_count, type: 'long'
    field :moments_count, type: 'long', value: ->(page) { page.moments_count }
    field :last_status_at, type: 'date'
    field :location, type: 'geo_point', value: ->(page) do
      next if !page.location.present? || page.location['lat'].is_a?(Numeric) || page.location['lng'].is_a?(Numeric)
      {
        lat: page.location['lat'], # Convert JSONB key `lat`
        lon: page.location['lng'], # Convert JSONB key `lng` to `lon`
      }
    end
    field :category_ids, type: 'long', value: ->(page) { page.page_categories.pluck(:id) }
    field :place_id, type: 'text'
    field :page_type, type: 'text'
    field :page_purpose, type: 'text'
    field :age_restrictions, type: 'long', value: ->(page) { page.page_access_age }
  end
end
