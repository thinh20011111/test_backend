# == Schema Information
#
# Table name: page_category_pages
#
#  id               :bigint(8)        not null, primary key
#  page_id          :bigint(8)        not null
#  page_category_id :bigint(8)        not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
class PageCategoryPage < ApplicationRecord
  belongs_to :page
  belongs_to :page_category
end
