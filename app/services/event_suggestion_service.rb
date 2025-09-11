# frozen_string_literal: true

class EventSuggestionService < BaseService
  # Push a status into home and mentions feeds
  # @param [Status] status
  include Redisable
  def call(event)
    return if event.banner_id.nil?
    # return if event.users_going_count < 5
    return if event.description.nil?
    @event = event
    deliver_to_accounts(event)
  end

  private

  def deliver_to_accounts(event)
    Rails.logger.debug "Delivering suggestion event #{event.id} to account"
    # blocked_account = (event.account.excluded_from_timeline_account_ids + block_page_id).uniq || []
    # followers = Account.where.not(id: event.event_accounts.pluck(:account_id) + exclude_account_ids_for + blocked_account)
    #                    .includes(:user).order('users.current_sign_in_at DESC NULLS LAST').limit(1000).select(:id)
    # SuggestWorker.push_bulk(followers) do |follower|
    #   [event.id, follower.id, 'event']
    # end
    # followers.each do |follower|
    #   SuggestionProducer.call({ entity_id: event.id, follower_id: follower.id, type: 'event' })
    # end
    timeline_key = 'suggestion:event'
    redis.zadd(timeline_key, Time.now.to_i, event.id)
    # SuggestWorker.new.perform(event.id, "108797394020005655", 'event')
  end

  def exclude_account_ids_for
    Account.where('id < ?', 0).pluck(:id)
  end

  def block_page_id
    PageBlock.where(page_id: @event.page_owner_id).pluck(:target_account_id) + BlockPage.where(page_id: @event.page_owner_id).pluck(:account_id)
  end
end
