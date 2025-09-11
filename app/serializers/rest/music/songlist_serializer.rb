# frozen_string_literal: true

class REST::Music::SonglistSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :name
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :banner, serializer: REST::Lightweight::MediaAttachmentSerializer

end
