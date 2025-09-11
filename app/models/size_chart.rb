# == Schema Information
#
# Table name: size_charts
#
#  id                     :bigint(8)        not null, primary key
#  account_id             :bigint(8)
#  page_id                :bigint(8)
#  title                  :string           not null
#  measurement_ids        :bigint(8)        default([]), is an Array
#  measurements_unit      :string
#  size_chart_category_id :bigint(8)
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#
class SizeChart < ApplicationRecord
  include Paginable
  include PgSearch::Model
  pg_search_scope :search_by_title, against: :title, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  include Cacheable
  belongs_to :page
  belongs_to :account
  has_many :size_chart_informations, dependent: :destroy
  has_many :products
  accepts_nested_attributes_for :size_chart_informations
  validates :title, uniqueness: { scope: :page_id }
  enum measurements_unit: {
    cm: 'cm',
    inch: 'inch',
  }
end
