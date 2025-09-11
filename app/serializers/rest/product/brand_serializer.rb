# frozen_string_literal: true

class REST::Product::BrandSerializer < ActiveModel::Serializer
  attributes :id, :name, :icon

  def id
    object.id.to_s
  end
end
