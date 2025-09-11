# frozen_string_literal: true

class REST::Product::ProductFollowerSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :product_id, :created_at, :updated_at
  belongs_to :account, serializer: REST::AccountSerializer

  def id
    object.id.to_s
  end

  def product_id
    object.product_id.to_s
  end
end