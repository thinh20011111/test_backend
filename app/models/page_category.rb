# == Schema Information
#
# Table name: page_categories
#
#  id               :bigint(8)        not null, primary key
#  text             :string           default(""), not null
#  code             :string           default(""), not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  related_category :string           default([]), is an Array
#
class PageCategory < ApplicationRecord
  include PgSearch::Model
  pg_search_scope :search_by_keyword, against: [:text], using: {
    tsearch: { prefix: true },
  }
end
