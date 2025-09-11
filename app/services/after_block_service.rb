# frozen_string_literal: true

class AfterBlockService < BaseService
  def call(account, target_account)
    @account        = account
    @target_account = target_account

    clear_home_feed!
    clear_list_feeds!
    clear_notifications!
    clear_conversations!
    clear_event_suggestion!
    clear_favourite_suggestion!
    clear_feed!
  end

  private

  def clear_home_feed!
    FeedManager.instance.clear_from_home(@account, @target_account, :home_friend)
    FeedManager.instance.clear_from_home(@account, @target_account, :home_group)
    FeedManager.instance.clear_from_home(@account, @target_account, :home_page)
    FeedManager.instance.clear_from_home(@account, @target_account, :moment)
    FeedManager.instance.clear_from_home(@account, @target_account, :watch)
    FeedManager.instance.clear_from_home(@account, @target_account, :comment)
    FeedManager.instance.clear_from_home(@account, @target_account, :friend)
    SuggestionManager.instance.clear_from_suggestion(@account, @target_account, :moment)
    SuggestionManager.instance.clear_from_suggestion(@account, @target_account, :watch)
    SuggestionManager.instance.unpush_from_suggestion(@account, @target_account, :account_moment)
    Group.where(id: @target_account.statuses.where.not(group_id: nil).pluck(:group_id)).select(:id).reorder(nil).find_in_batches do |groups|
      UnmergeStatusGroupWorker.push_bulk(groups) do |group|
        [@account.id, @target_account.id, group.id]
      end
    end
    Group.where(id: @account.statuses.where.not(group_id: nil).pluck(:group_id)).select(:id).reorder(nil).find_in_batches do |groups|
        UnmergeStatusGroupWorker.push_bulk(groups) do |group|
          [@target_account.id, @account.id, group.id]
        end
    end
  end

  def clear_list_feeds!
    FeedManager.instance.clear_from_lists(@account, @target_account)
  end

  def clear_conversations!
    AccountConversation.where(account: @account).where('? = ANY(participant_account_ids)', @target_account.id).in_batches.destroy_all
  end

  def clear_notifications!
    Notification.where(account: @account).where(from_account: @target_account).in_batches.delete_all
  end

  def clear_event_suggestion!
    SuggestionManager.instance.clear_event_suggestion(@account, @target_account)
  end

  def clear_favourite_suggestion!
    FeedManager.instance.unmerge_from_favourite(@account, @target_account)
  end

  def clear_feed!
    $redis.srem("follower:#{@account.id}", @target_account.id)
    Status.where(page_id: nil, account_id: @account.id, post_type: [:default, :moment]).select(:id, :post_type).find_each do |status|
      user_id = @target_account.id
      type = status.post_type == 'moment' ? 'moment_feed' : 'feed'
      UserRedisSearch.remove_item(type, user_id, status.id)
    end
    # follower_mongo = FollowerMongo.find_by(user_id: @account.id)
    # follower_mongo.followers = follower_mongo.followers - [@target_account.id]
    # follower_mongo.save
    rescue StandardError => e
      puts e.message
  end
end
