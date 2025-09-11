# frozen_string_literal: true

module ProductInteractions
  extend ActiveSupport::Concern

  class_methods do

    def follow_product(product_ids, account_id)
      follow_mapping(ProductFollower.where(product_id: product_ids, account_id: account_id), :product_id)
    end

    def host_product(product_ids, account_id)
      follow_mapping(Product.where(id: product_ids, account_id: account_id), :id)
    end

    private

    def follow_mapping(query, field)
      query.pluck(field).index_with(true)
    end
  end
end
