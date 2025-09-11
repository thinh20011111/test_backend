# == Schema Information
#
# Table name: product_options
#
#  id         :bigint(8)        not null, primary key
#  product_id :bigint(8)
#  name       :string           not null
#  position   :string           not null
#  values     :string           default([]), not null, is an Array
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class ProductOption < ApplicationRecord
  belongs_to :product, optional: true
  validates :name, uniqueness: { scope: [:product_id, :values] }
end
