# frozen_string_literal: true

class GroupsIndex < Chewy::Index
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
        stopwords: '_vietnamese_'
      }
    },
    tokenizer: {
      edge_ngram_tokenizer: {
        type: 'edge_ngram',
        min_gram: 1,
        max_gram: 15,
        token_chars: %w(letter digit)
      },
    },
  }

  index_scope ::Group.active.where(status: :active), delete_if: ->(group) { group.destroyed? || !group.inactivate_reason.nil? || group.status != 'active' }

  root date_detection: false do
    field :id, type: 'long'
    field :title, type: 'text', analyzer: 'content' do
      field :content, type: 'text', analyzer: 'content', search_analyzer: 'content'
      field :autocomplete, type: 'text', analyzer: 'edge_ngram_analyzer', search_analyzer: 'edge_ngram_analyzer'
    end
    field :account_id, type: 'long'
    field :member_count, type: 'long'
    field :request_member_count, type: 'long'
    field :statuses_count, type: 'long'
    field :moments_count, type: 'long', value: ->(group) { group.moments_count }
    field :last_status_at, type: 'date'
    field :is_private, type: 'boolean'
    field :is_visible, type: 'boolean'
  end
end
