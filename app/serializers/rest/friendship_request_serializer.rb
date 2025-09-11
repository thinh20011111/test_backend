# frozen_string_literal: true

class REST::FriendshipRequestSerializer < ActiveModel::Serializer
  attributes :created_at
  belongs_to :target_account, serializer: REST::Lightweight::AccountSerializer
end
