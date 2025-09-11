# frozen_string_literal: true

module SuggestionCommentFavouriteControllerConcern
  extend ActiveSupport::Concern

  def suggestion_favourites(status_ids)
    favourites=[]
    if home_favourite_statuses.present?
      favourites = cache_collection Favourite.where(id: home_favourite_statuses, status_id: status_ids), Status::favourite_associated
      favourites = favourites.group_by(&:status_id)
    end
    favourites
  end

  def suggestion_comments(status_ids)
    if home_comment_statuses.present?
      comments = cache_collection Status.where(id: home_comment_statuses, in_reply_to_id: status_ids).cache_ids, Status.comment_associated
      comments = comments.group_by(&:in_reply_to_id)
    end
    comments
  end

  def home_comment_statuses
    account_home_comment.get(
      limit_param(200)
    )
  end

  def home_favourite_statuses
    account_favourite_feed.get(
      limit_param(200)
    )
  end

  def account_favourite_feed
    FavouriteFeed.new(current_account.id)
  end

  def account_home_comment
    CommentFeed.new(current_account)
  end

end
