# frozen_string_literal: true

class REST::BookmarkSerializer < ActiveModel::Serializer
  attributes :id, :account_id, :created_at, :updated_at

  belongs_to :bookmark_collection, serializer: REST::BookmarkCollectionSerializer
  belongs_to :status, if: :status_type?, serializer: REST::Lightweight::StatusSerializer
  belongs_to :page, if: :page_type?, serializer: REST::Lightweight::PageSerializer

  def id
    object.id.to_s
  end

  def account_id
    object.account_id.to_s
  end

  def status_type?
    object.entity_type == 'Status'
  end

  def page_type?
    object.entity_type == 'Page'
  end
end
