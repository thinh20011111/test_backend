# frozen_string_literal: true

class REST::AccountFeaturedContentSerializer < ActiveModel::Serializer
  attributes :id, :title, :media_count, :created_at, :updated_at
  belongs_to :banner, serializer: REST::MediaAttachmentSerializer
end
