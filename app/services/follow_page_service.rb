# frozen_string_literal: true

class FollowPageService < BaseService
  include Redisable
  include Payloadable
  include DomainControlHelper

  def call(source_account, page, _options = {})
    @source_account = source_account
    @page = page
    raise ActiveRecord::RecordNotFound if following_not_possible?
    raise Mastodon::NotPermittedError  if following_not_allowed?

    ActivityTracker.increment('activity:interactions')

    # When an account follows someone for the first time, avoid showing
    # an empty home feed while the follow request is being processed
    # and the feeds are being merged
    Rails.cache.delete_matched("page_relationship:#{@source_account[:id]}:#{@page[:id]}")
    EntityProducer.call({ account: source_account[:id], entity_id: page[:id], entity_type: 'page', action: 'read' }) if @page.push_gorse?
    direct_follow!
  end

  private

  def mark_home_feed_as_partial!
    redis.set("account:#{@source_account.id}:regeneration", true, nx: true, ex: 1.day.seconds)
  end

  def following_not_possible?
    @page.nil? || @source_account.nil?
  end

  def following_not_allowed?
    # domain_not_allowed?(@page.domain) || @page.blocking?(@source_account) || @source_account.blocking?(@page) || @page.moved? || (!@page.local? && @page.ostatus?) || @source_account.domain_blocking?(@page.domain)
    false
  end

  def direct_follow!
    follow = @source_account.follow_page!(@page)
    @payload = Oj.dump(event: :like, payload: REST::Lightweight::PageLikeSerializer.new(follow))
    streaming_redis = Redis.new(REDIS_STREAMING_PARAMS)
    streaming_redis.publish("like:#{@page.id}", @payload)

    @page.page_accounts.take(10).each do |page_account|
      LocalNotificationWorker.perform_async(page_account.account_id, follow.id, follow.class.name, :page_follow)
      LocalNotificationProducer.call({ receiver_account_id: page_account.account_id, activity_id: follow.id, activity_class_name: follow.class.name, type: :page_follow })
    end
    MergePageWorker.perform_async(@page.id, @source_account.id)
    follow
  end
end
