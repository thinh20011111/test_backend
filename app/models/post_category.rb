# == Schema Information
#
# Table name: post_categories
#
#  id         :bigint(8)        not null, primary key
#  name       :string           not null
#  parent_id  :bigint(8)
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  code       :string
#
class PostCategory < ApplicationRecord
    include Cacheable
    has_many :subcategories, class_name: 'PostCategory', foreign_key: 'parent_id', dependent: :destroy
    belongs_to :parent_category, class_name: 'PostCategory', optional: true
end
