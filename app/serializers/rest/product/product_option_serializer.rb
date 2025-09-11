# frozen_string_literal: true

class REST::Product::ProductOptionSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :product_id, :name, :position, :values, :created_at, :updated_at

  def id
    object.id.to_s
  end

  def product_id
    object.product_id.to_s
  end

end
