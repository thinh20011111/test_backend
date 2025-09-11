# frozen_string_literal: true

class REST::Notification::CommentFavouriteSerializer < ActiveModel::Serializer
  attributes :id, :custom_vote_type

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :page, serializer: REST::Lightweight::LitePageSerializer
  belongs_to :comment, serializer: REST::Notification::CommentSerializer
end
