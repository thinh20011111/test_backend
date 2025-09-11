# frozen_string_literal: true

class PageUnfavouriteCommentService < BaseService
  include Payloadable

  def call(page_id, status)
    favourite = CommentFavourite.find_by!(page_id: page_id, status: status)
    favourite.destroy!

    Notification.where(activity_id: favourite.id, activity_type: CommentFavourite.class.name).destroy_all
    favourite
  end
end
