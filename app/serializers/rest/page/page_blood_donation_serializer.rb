# frozen_string_literal: true

class REST::Page::PageBloodDonationSerializer < ActiveModel::Serializer

  attributes :id, :phone_number, :email, :status, :note
  belongs_to :page, serializer: REST::Lightweight::PageSerializer
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :account_approve, serializer: REST::Lightweight::AccountApproveSerializer

  def id
    object.id.to_s
  end


end
