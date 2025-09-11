# frozen_string_literal: true

class REST::Lightweight::PageBloodDonationSerializer < ActiveModel::Serializer

  attributes :id, :phone_number, :email, :status, :note

  def id
    object.id.to_s
  end


end
