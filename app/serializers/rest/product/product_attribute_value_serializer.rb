# frozen_string_literal: true

class REST::Product::ProductAttributeValueSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :value, :is_default

  def id
    object.id.to_s
  end
end
