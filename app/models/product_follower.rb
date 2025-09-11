# == Schema Information
#
# Table name: product_followers
#
#  id         :bigint(8)        not null, primary key
#  product_id :bigint(8)
#  account_id :bigint(8)
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class ProductFollower < ApplicationRecord
  include Paginable
  belongs_to :product
  belongs_to :account

  after_create :increment_followers_count
  after_destroy :decrement_followers_count
  after_commit :remove_relationship

  def increment_followers_count
    product&.increment!(:followers_count)
  end

  def decrement_followers_count
    product&.decrement!(:followers_count)
  end

  def remove_relationship
    Rails.cache.delete_matched("product_relationships:#{account_id}:#{product_id}")
  end
end
