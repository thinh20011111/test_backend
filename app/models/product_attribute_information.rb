# == Schema Information
#
# Table name: product_attribute_informations
#
#  id                   :bigint(8)        not null, primary key
#  product_id           :bigint(8)        not null
#  product_attribute_id :bigint(8)        not null
#  name                 :string           not null
#  value                :string           default([]), is an Array
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  unit                 :string
#
class ProductAttributeInformation < ApplicationRecord
  belongs_to :product
  belongs_to :product_attribute
end
