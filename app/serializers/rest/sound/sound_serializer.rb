# frozen_string_literal: true

class REST::Sound::SoundSerializer < ActiveModel::Serializer
  include RoutingHelper
  attributes :id, :name, :created_at, :updated_at, :author, :status

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :media, serializer: REST::Lightweight::MediaAttachmentSerializer
  belongs_to :banner, serializer: REST::Lightweight::MediaAttachmentSerializer
  belongs_to :account_approve, serializer: REST::Lightweight::AccountApproveSerializer
end
