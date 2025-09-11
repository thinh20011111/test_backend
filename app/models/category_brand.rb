# == Schema Information
#
# Table name: category_brands
#
#  id                  :bigint(8)        not null, primary key
#  product_category_id :bigint(8)        not null
#  brand_id            :bigint(8)        not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#
class CategoryBrand < ApplicationRecord
  belongs_to :product_category
  belongs_to :brand
end
