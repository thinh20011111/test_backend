# frozen_string_literal: true

class REST::CommentFavouriteSerializer < ActiveModel::Serializer
  attributes :id, :custom_vote_type, :comment_id
  attribute :suggested_by, if: :show_suggested_by?

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :page, serializer: REST::Lightweight::LitePageSerializer

  def comment_id
    object.comment_id.to_s
  end

  def show_suggested_by?
    !object.suggested_by.nil?
  end
end
