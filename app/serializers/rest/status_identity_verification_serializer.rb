# frozen_string_literal: true

class REST::StatusIdentityVerificationSerializer < ActiveModel::Serializer

  attributes :id, :status, :name, :phone_number
  attribute :note, if: :status_identity_verification?

  def status_identity_verification?
    object.status == 'rejected'
  end
  belongs_to :identity_card_front, serializer: REST::Lightweight::MediaAttachmentSerializer
  belongs_to :identity_card_back, serializer: REST::Lightweight::MediaAttachmentSerializer
  belongs_to :identity_verification_video, serializer: REST::Lightweight::MediaAttachmentSerializer
  
end
