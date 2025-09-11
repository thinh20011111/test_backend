# frozen_string_literal: true

class REST::Page::PageEarnMoneySerializer < ActiveModel::Serializer

  attributes :id, :tax_code, :company, :status, :note, :updated_at
  belongs_to :business_registration, serializer: REST::Lightweight::MediaAttachmentSerializer

  def id
    object.id.to_s
  end

end
