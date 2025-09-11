# frozen_string_literal: true

class REST::Product::ProductAttributeSerializer < ActiveModel::Serializer
  attributes :id, :name, :code, :data_type, :count_values, :list_units

  has_many :product_attribute_values, serializer: REST::Product::ProductAttributeValueSerializer

  def id
    object.id.to_s
  end

  def product_attribute_values
    if current_user.staff?
      object.product_attribute_values.where(is_default: true)
    else
      object.product_attribute_values.where(is_default: true)
            .or(object.product_attribute_values.where(account_id: current_user.account.id))
            .order(is_default: :desc)
    end
  end
end
