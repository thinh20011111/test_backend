# frozen_string_literal: true

class REST::FriendshipSerializer < ActiveModel::Serializer
  attributes :created_at
  belongs_to :account, serializer: REST::RelationshipCurrentAccountSerializer
end
