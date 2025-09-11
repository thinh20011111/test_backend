# == Schema Information
#
# Table name: product_keywords
#
#  id                  :bigint(8)        not null, primary key
#  name                :string           not null
#  product_category_id :bigint(8)
#  score               :bigint(8)        default(1), not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#
class ProductKeyword < ApplicationRecord
  belongs_to :product_category
  update_index('product_keywords', :self)
end
