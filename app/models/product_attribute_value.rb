# == Schema Information
#
# Table name: product_attribute_values
#
#  id                   :bigint(8)        not null, primary key
#  account_id           :bigint(8)
#  product_attribute_id :bigint(8)
#  value                :text             not null
#  is_default           :boolean          default(TRUE), not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#
class ProductAttributeValue < ApplicationRecord
  belongs_to :account, optional: true
  belongs_to :product_attribute
end
