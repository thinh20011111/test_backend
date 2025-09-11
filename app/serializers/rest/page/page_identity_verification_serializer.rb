# frozen_string_literal: true

class REST::Page::PageIdentityVerificationSerializer < ActiveModel::Serializer

  attributes :id, :tax_code, :company, :status, :note, :updated_at
  belongs_to :page, serializer: REST::Lightweight::PageSerializer
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :business_registration, serializer: REST::Lightweight::MediaAttachmentSerializer
  belongs_to :account_approve, serializer: REST::Lightweight::AccountApproveSerializer

  def id
    object.id.to_s
  end


end
