class FollowerMongo
  # include Mongoid::Document
  # include Mongoid::Timestamps
  # field :user_id, type: BSON::Int64
  # field :followers, type: Array
  # index({ user_id: 1 })
end
