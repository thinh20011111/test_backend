# == Schema Information
#
# Table name: category_attributes
#
#  id                   :bigint(8)        not null, primary key
#  product_category_id  :bigint(8)        not null
#  product_attribute_id :bigint(8)        not null
#  position             :float            not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#
class CategoryAttribute < ApplicationRecord
  belongs_to :product_category
  belongs_to :product_attribute
end
