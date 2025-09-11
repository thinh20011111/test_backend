# frozen_string_literal: true

class StatusesIndex < Chewy::Index
  settings index: { refresh_interval: '15m' }, analysis: {
    # filter: {
    #   vi_stop: {
    #     type: 'stop',
    #     stopwords: '_vi_',
    #   },
    #   vi_stemmer: {
    #     type: 'stemmer',
    #     language: 'vi',
    #   },
    #   vi_possessive_stemmer: {
    #     type: 'stemmer',
    #     language: 'possessive_vi',
    #   },
    # },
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
    },
  }

  index_scope ::Status.unscoped.kept.includes(:media_attachments, :preloadable_poll)

  crutch :mentions do |collection|
    data = ::Mention.where(status_id: collection.map(&:id)).where(account: Account.local, silent: false).pluck(:status_id, :account_id)
    data.each.with_object({}) { |(id, name), result| (result[id] ||= []).push(name) }
  end

  crutch :status_tags do |collection|
    data = ::StatusTag.where(status_id: collection.map(&:id)).where(entity_type: Account.name, silent: false).pluck(:status_id, :entity_id)
    data.each.with_object({}) { |(id, name), result| (result[id] ||= []).push(name) }
  end

  crutch :favourites do |collection|
    data = ::Favourite.where(status_id: collection.map(&:id)).where(account: Account.local).pluck(:status_id, :account_id)
    data.each.with_object({}) { |(id, name), result| (result[id] ||= []).push(name) }
  end

  crutch :reblogs do |collection|
    data = ::Status.where(reblog_of_id: collection.map(&:id)).where(account: Account.local).pluck(:reblog_of_id, :account_id)
    data.each.with_object({}) { |(id, name), result| (result[id] ||= []).push(name) }
  end

  crutch :bookmarks do |collection|
    data = ::Bookmark.where(entity_id: collection.map(&:id)).where(account: Account.local).pluck(:entity_id, :account_id)
    data.each.with_object({}) { |(id, name), result| (result[id] ||= []).push(name) }
  end

  root date_detection: false do
    field :id, type: 'long'
    field :account_id, type: 'long'

    field :group_id, type: 'long'
    field :page_id, type: 'long'
    field :post_category_id, type: 'long'
    field :page_owner_id, type: 'long'
    field :text, type: 'text', value: ->(status) { [status.spoiler_text, Formatter.instance.plaintext(status)].concat(status.media_attachments.map(&:description)).concat(status.preloadable_poll ? status.preloadable_poll.options : []).join("\n\n") } do
      field :stemmed, type: 'text', analyzer: 'content'
    end

    field :searchable_by, type: 'long', value: ->(status, crutches) { status.searchable_by(crutches) }
    field :post_type, type: 'text'
    field :visibility, type: 'text'
    field :processing, type: 'text'
    field :in_reply_to_id, type: 'text'
    field :backdated_timestamp, type: 'long'
    field :private_group, type: 'boolean', value: ->(status) {status.group.present? ? status.group.is_private : false}
  end
end
