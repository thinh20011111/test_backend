# frozen_string_literal: true

class NotificationInsertWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(status_id, id, type = :home, score = nil, redistribute = false)
    @type     = type.to_sym
    @score    = score
 
    @status   = Status.find(status_id)
    @redistribute = redistribute
    case @type
    when :home, :home_friend, :home_group, :home_page, :friend, :group, :event
      @follower = Account.find(id)
      
    when :comment
      @follower = Account.find(id)
    when :moment
      @follower = Account.find(id)
    when :watch, :livestream, :livestream_game, :livestream_marketplace
      @follower = Account.find(id)
    when :list
      @list     = List.find(id)
      @follower = @list.account
    end
   
    check_and_insert
  rescue ActiveRecord::RecordNotFound
    true
  end

  private

  def check_and_insert
    # return if feed_filtered?
   
    # perform_push
    perform_notify if notify?
  end

  def feed_filtered?
    case @type
    when :home, :home_friend, :home_group, :home_page, :friend, :group
      FeedManager.instance.filter?(:home, @status, @follower)
    when :list
      FeedManager.instance.filter?(:list, @status, @list)
    when :moment
      FeedManager.instance.filter?(:moment, @status, @follower)
    when :watch
      FeedManager.instance.filter?(:watch, @status, @follower)
    when :livestream, :livestream_game, :livestream_marketplace
      FeedManager.instance.filter?(:livestream, @status, @follower)
    when :comment
      FeedManager.instance.filter?(:comment, @status, @follower)
    end
  end

  def notify?
    return false if ![:home, :home_friend, :home_group, :home_page, :comment].include?(@type) || @redistribute
    true
  end

  def perform_push
    case @type
    when :home, :home_friend, :home_group, :home_page
      FeedManager.instance.push_to_home(@follower, @status, @score, @type)
    when :friend
      FeedManager.instance.push_to_friend(@follower, @status, @score)
    when :group
      FeedManager.instance.push_to_group_account(@follower, @status, @score)
    when :list
      FeedManager.instance.push_to_list(@list, @status)
    when :moment
      FeedManager.instance.push_to_moment(@follower, @status)
    when :watch
      FeedManager.instance.push_to_watch(@follower, @status)
    when :livestream
      FeedManager.instance.push_to_livestream(@follower, @status)
    when :livestream_game
      FeedManager.instance.push_to_livestream_game(@follower, @status)
    when :livestream_marketplace
      FeedManager.instance.push_to_livestream_marketplace(@follower, @status)
    when :comment
      FeedManager.instance.push_to_comment(@follower, @status)
    end
  end

  def perform_notify
    notification_type = :status
    notification_type = @type if @type == :comment
    # handle block spam create status from page
    # maybe block spam other subsystems
    #
    # if !AllowNotificationPost.where(status_id: [@status.in_reply_to_id, @status.reblog_of_id], account_id: @follower.id, allow: false).exists? && Notification.where(account_id: @follower.id, from_account_id: @status.account_id, type: :status)
    #                                                                                                                                                           .where('created_at > ?', Time.now - Notification::TIME_SPAM.hour)
    #                                                                                                                                                           .blank?
    #   NotifyService.new.call(@follower, notification_type, @status)
    # end
    NotifyService.new.call(@follower, notification_type, @status)
  end
end
