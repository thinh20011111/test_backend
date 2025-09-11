# frozen_string_literal: true

class FavouriteInsertWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(favourite_id, id)
    @favourite = Favourite.find(favourite_id)
    @follower = Account.find(id)
    @status = @favourite.status
    return if @status.nil?
    check_and_insert
  rescue ActiveRecord::RecordNotFound
    true
  end

  private

  def check_and_insert
    return if feed_filtered?

    perform_push
    # perform_notify if notify?
  end

  def feed_filtered?
    FeedManager.instance.filter?(:favourite, @status, @follower)
  end

  def notify?
    return false if @status.reblog? || (@status.reply? && @status.in_reply_to_account_id != @status.account_id)

    Follow.find_by(account: @follower, target_account: @status.account)&.notify?
  end

  def perform_push
    FeedManager.instance.push_to_favourites(@follower, @favourite)
  end

  def perform_notify
    unless AllowNotificationPost.where(status_id: @favourite.status_id, account_id: @follower.id, allow: false).exists?
      NotifyService.new.call(@follower, :favourite, @favourite)
    end
  end
end
