# frozen_string_literal: true

class REST::IdentityVerificationSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :status, :note, :name, :phone_number, :created_at, :updated_at

  belongs_to :account, serializer: REST::AccountSerializer
  has_one :identity_card_front, serializer: REST::MediaAttachmentSerializer
  has_one :identity_card_back, serializer: REST::MediaAttachmentSerializer
  has_one :identity_verification_video, serializer: REST::MediaAttachmentSerializer
  belongs_to :account_approve, serializer: REST::Lightweight::AccountApproveSerializer

  def id
    object.id.to_s
  end
end
