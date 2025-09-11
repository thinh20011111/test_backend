# frozen_string_literal: true

class AccountsIndex < Chewy::Index
  settings index: { refresh_interval: '5m' }, analysis: {
    analyzer: {
      content: {
        tokenizer: 'vi_tokenizer',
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

  index_scope ::Account.searchable.includes(:account_stat), delete_if: ->(account) { account.destroyed? || !account.searchable? || account.locked? }

  root date_detection: false do
    field :id, type: 'long'

    field :display_name, type: 'text', analyzer: 'content' do
      field :content, type: 'text', analyzer: 'content', search_analyzer: 'content'
      field :autocomplete, type: 'text', analyzer: 'edge_ngram_analyzer', search_analyzer: 'edge_ngram_analyzer'
    end

    field :acct, type: 'text', analyzer: 'content', value: ->(account) { [account.username, account.domain].compact.join('@') } do
      field :content, type: 'text', analyzer: 'content', search_analyzer: 'content'
      field :autocomplete, type: 'text', analyzer: 'edge_ngram_analyzer', search_analyzer: 'edge_ngram_analyzer'
      field :keyword, type: 'keyword'
    end

    field :following_count, type: 'long', value: ->(account) { account.following.local.count }
    field :followers_count, type: 'long', value: ->(account) { account.followers.local.count }
    field :moments_count, type: 'long', value: ->(account) { account.moments_count }
    field :last_status_at, type: 'date', value: ->(account) { account.last_status_at || account.created_at }
    field :location, type: 'geo_point', value: ->(account) do
      next if !account.location.present? || !account.location['lat'].is_a?(Numeric) || !account.location['lng'].is_a?(Numeric)
      {
        lat: account.location['lat'], # Convert JSONB key `lat`
        lon: account.location['lng'], # Convert JSONB key `lng` to `lon`
      }
    end
    field :locked, type: 'boolean'
  end
end
