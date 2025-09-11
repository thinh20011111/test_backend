# frozen_string_literal: true

class REST::Marketplace::ProductCategorySerializer < ActiveModel::Serializer
  attributes :key, :value

  def serializable_hash(_a, _b, _options = {})
    @object.map do |key, value|
      product_category = ProductCategory.find_by(id: key)
      { product_category: product_category, product_counts: value }
    end
  end
end
