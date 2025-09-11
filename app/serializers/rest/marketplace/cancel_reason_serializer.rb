# frozen_string_literal: true

class REST::Marketplace::CancelReasonSerializer < ActiveModel::Serializer

  attributes :id, :text, :cancel_type

  def id
    object.id.to_s
  end
end
