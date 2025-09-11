# frozen_string_literal: true

class REST::Marketplace::SizeChartCategorySerializer < ActiveModel::Serializer
  attributes :id, :title, :product_category_ids, :created_at, :updated_at

  def id
    object.id.to_s
  end
end
