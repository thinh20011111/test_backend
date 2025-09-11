# frozen_string_literal: true

class REST::Product::ProductRatingSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :order_id, :product_id, :product_variant_id, :account_id, :rating_point, :allow_update_rating
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :comment, serializer: REST::Product::RatingSerializer

  def id
    object.id.to_s
  end

  def order_id
    object.order_id.to_s
  end

  def product_id
    object.product_id.to_s
  end

  def account_id
    object.account_id.to_s
  end
end
