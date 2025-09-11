# == Schema Information
#
# Table name: product_ratings
#
#  id                  :bigint(8)        not null, primary key
#  account_id          :bigint(8)
#  product_id          :bigint(8)
#  order_id            :bigint(8)
#  product_variant_id  :bigint(8)
#  comment_id          :bigint(8)
#  rating_point        :integer
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  allow_update_rating :boolean          default(TRUE)
#  page_id             :bigint(8)
#
class ProductRating < ApplicationRecord
  include Paginable
  include Cacheable
  belongs_to :account
  belongs_to :product
  belongs_to :order
  belongs_to :product_variant
  belongs_to :comment, class_name: 'Status', foreign_key: 'comment_id', optional: true
  enum rating_point: %w(1 2 3 4 5), _suffix: :rating

  after_create :increment_product_rating
  after_update :recalculation_product_rating
  before_destroy :decrement_product_rating

  def increment_product_rating
    product&.increment!(:rating_count)
    page = Page.find_by(id: product.page_id)
    page&.increment!(:rating_product_count)
    product&.increment!(:rating_sum, attributes['rating_point'].to_i)
    point = product.rating_sum.to_f / product.rating_count
    product.update!(rating: point.round(1))
  end

  def decrement_product_rating
    product&.decrement!(:rating_count)
    page = Page.find_by(id: product.page_id)
    page&.decrement!(:rating_product_count)
    if product.rating_count.zero?
      product.update!(rating: 0)
    else
      product&.decrement!(:rating_sum, attributes['rating_point'].to_i)
      point = product.rating_sum.to_f / product.rating_count
      product.update!(rating: point.round(1))
    end
  end

  def recalculation_product_rating
    tmp = attributes['rating_point'].to_i - rating_point_before_last_save.to_i
    product&.increment!(:rating_sum, tmp)
    point = product.rating_sum.to_f / product.rating_count
    product.update!(rating: point.round(1))
  end
end
