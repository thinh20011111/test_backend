# frozen_string_literal: true

class PlaylistsIndex < Chewy::Index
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


  index_scope ::Playlist.all, delete_if: ->(playlist) { playlist.destroyed? }
  root date_detection: false do
    field :name, type: 'text', analyzer: 'content' do
      field :edge_ngram, type: 'text', analyzer: 'content', search_analyzer: 'content'
      field :autocomplete, type: 'text', analyzer: 'edge_ngram_analyzer', search_analyzer: 'edge_ngram_analyzer'
    end
   
    field :code, type: 'text'
    field :account_id, type: 'long'
    field :page_owner_id, type: 'long'
    field :music_category_id, type: 'long'
    field :views_count
    field :updated_at, type: 'date'
    field :status, type: 'text'
  end
end
