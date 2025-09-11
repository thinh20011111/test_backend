# == Schema Information
#
# Table name: product_attributes
#
#  id           :bigint(8)        not null, primary key
#  name         :string           not null
#  code         :string           not null
#  data_type    :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  count_values :integer
#  list_units   :string           is an Array
#
class ProductAttribute < ApplicationRecord
  include Cacheable
  include Paginable
  include PgSearch::Model
  pg_search_scope :search_by_title, against: :name, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  validates :code, presence: true, uniqueness: true
  validates :count_values, presence: true, if: :data_type_options?
  has_many :product_attribute_values, dependent: :destroy
  accepts_nested_attributes_for :product_attribute_values

  has_many :category_attributes, dependent: :destroy
  has_many :product_categories, through: :category_attributes

  enum data_type: {
    string: 'string',
    options: 'options',
    date: 'date',
  }

  def data_type_options?
    data_type == 'options'
  end
end
