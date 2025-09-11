# frozen_string_literal: true

class REST::Admin::TagSerializer < REST::TagSerializer
  attributes :id, :trendable, :usable, :requires_review, :history, :uses_count
  belongs_to :account_approve, serializer: REST::Lightweight::AccountApproveSerializer

  def id
    object.id.to_s
  end

  def requires_review
    object.requires_review?
  end

  def uses_count
    tag_feed.total || 0
  end

  def tag_feed
    TagFeed.new(
      object,
      current_user.account
    )
  end
end
