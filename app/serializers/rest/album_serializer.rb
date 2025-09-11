# frozen_string_literal: true

class REST::AlbumSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :title, :description, :visibility, :media_count, :statuses_count, :created_at, :category
  # belongs_to :account
  has_one :media_attachment, serializer: REST::MediaAttachmentSerializer
end
