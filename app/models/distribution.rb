# == Schema Information
#
# Table name: distributions
#
#  id          :bigint(8)        not null, primary key
#  entity_id   :bigint(8)        not null
#  entity_type :string           not null
#  account_id  :bigint(8)        not null
#  score       :bigint(8)
#  key         :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  source_id   :bigint(8)
#  source_type :string
#
class Distribution < ApplicationRecord
  include Redisable
  belongs_to :entity, polymorphic: true, optional: true
  belongs_to :account
  after_create :add_redis
  after_destroy :remove_redis

  def add_redis
    redis.zadd(key, score, entity_id)
  end

  def remove_redis
    redis.zrem(key, entity_id)
  end

end
