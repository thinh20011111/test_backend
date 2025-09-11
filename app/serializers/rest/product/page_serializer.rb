# frozen_string_literal: true

class REST::Product::PageSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :avatar_id, :title, :username

  def id
    object.id.to_s
  end

  def avatar_id
    object.avatar_id.to_s
  end
end
