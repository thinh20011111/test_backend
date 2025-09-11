# == Schema Information
#
# Table name: size_chart_categories
#
#  id                   :bigint(8)        not null, primary key
#  title                :string           not null
#  product_category_ids :bigint(8)        default([]), is an Array
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#
class SizeChartCategory < ApplicationRecord
  include Paginable
  include PgSearch::Model
  pg_search_scope :search_by_title, against: :title, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  include Cacheable
end
