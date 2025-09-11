# == Schema Information
#
# Table name: product_categories
#
#  id                 :bigint(8)        not null, primary key
#  text               :string
#  parent_category_id :bigint(8)
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  icon               :string
#  reference_id       :bigint(8)
#  has_children       :boolean
#  parent_tree        :string           default([]), is an Array
#
class ProductCategory < ApplicationRecord
  has_many :subcategories, class_name: 'ProductCategory', foreign_key: 'parent_category_id', dependent: :destroy
  belongs_to :parent_category, class_name: 'ProductCategory', optional: true
  has_many :products
  has_many :category_attributes, -> { order(position: :desc) }
  has_many :product_attributes, through: :category_attributes
  has_many :category_brands
  has_many :brands, through: :category_brands
  include Cacheable
  include PgSearch::Model

  pg_search_scope :search_by_title, against: :text, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }

  def self.all_subcategories_ids(category_id)
    subcategories_ids_query = <<~SQL
      WITH RECURSIVE subcategories_ids_cte(id) AS (
        SELECT id FROM product_categories WHERE id = ?
        UNION ALL
        SELECT pc.id FROM product_categories pc
        INNER JOIN subcategories_ids_cte cte ON cte.id = pc.parent_category_id
      )
      SELECT id FROM subcategories_ids_cte
    SQL

    connection.execute(sanitize_sql_array([subcategories_ids_query, category_id])).values.flatten
  end
end
