# frozen_string_literal: true

class REST::TagSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :name, :url, :history, :uses_count

  def url
    tag_url(object)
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
