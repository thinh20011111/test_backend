# frozen_string_literal: true

class REST::Course::ParticipantSerializer < ActiveModel::Serializer
  attributes :id, :price, :created_at, :updated_at

  belongs_to :account, serializer: REST::AccountSerializer
  
  def id
    object.id.to_s
  end
end
