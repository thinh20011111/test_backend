# frozen_string_literal: true

class REST::Lightweight::SoundSerializer < ActiveModel::Serializer
  include RoutingHelper
  attributes :id, :name, :created_at, :updated_at, :author
  belongs_to :media, serializer: REST::Lightweight::MediaAttachmentSerializer
  belongs_to :banner, serializer: REST::Lightweight::MediaAttachmentSerializer
end
