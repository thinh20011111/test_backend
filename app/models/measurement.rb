# == Schema Information
#
# Table name: measurements
#
#  id                     :bigint(8)        not null, primary key
#  title                  :string           not null
#  measurement_type       :string           not null
#  code                   :string
#  values                 :string           default([]), is an Array
#  size_chart_category_id :bigint(8)
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#
class Measurement < ApplicationRecord
  include Cacheable
  include Paginable
  include PgSearch::Model
  belongs_to :size_chart_category
  pg_search_scope :search_by_title, against: :title, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  enum measurement_type: {
    size_measurements: 'size_measurements',
    other_measurements: 'other_measurements',
  }
end
