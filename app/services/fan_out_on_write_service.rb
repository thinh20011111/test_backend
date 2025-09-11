# frozen_string_literal: true

class FanOutOnWriteService < BaseService
  # Push a status into home and mentions feeds
  # @param [Status] status
  def call(status)
    raise Mastodon::RaceConditionError if status.visibility.nil?
    return if status.reply?
    return if status.private_visibility?
    return if status.draft_visibility?
    return if status.pending_visibility?
    return if status.scheduled_visibility?
    return if status.page_id && (status.page.nil? || status.page.status != 'active')
    return if status.group_id && (status.group.nil? || !status.group.inactivate_reason.nil? || status.group.status != 'active')
    return if status.page_owner_id.nil? && (status.account.nil? || status.account.locked? || status.account.suspended?)

    return if status.post_type == 'event_banner'

    deliver_to_self(status) if status.account.local? && !['moment'].include?(status.post_type)
    if status.post_type == 'moment'
      deliver_to_moments(status)
      # deliver_to_suggestions(status)
    elsif status.post_type == 'watch'
      deliver_to_watches(status)
      # deliver_to_suggestions(status)
    elsif status.post_type == 'livestream'
      deliver_to_livestream(status)
      # deliver_to_suggestions(status)
    elsif status.direct_visibility?
      deliver_to_mentioned_followers(status)
      deliver_to_own_conversation(status)
    elsif status.limited_visibility?
      deliver_to_mentioned_followers(status)
    else

      deliver_to_followers(status)
      deliver_to_lists(status)
    end

    return if status.account.silenced? || !status.public_visibility? || status.reblog?

    # render_anonymous_payload(status)

    deliver_to_hashtags(status)

    unless %w(moment watch).include?(status.post_type)
      deliver_to_public(status)
      deliver_to_media(status) if status.media_attachments.any?
    end
  end

  # private

  def notify_to_followers(status)
    if status.event
      Account.includes(:event_accounts)
             .where(event_accounts: { event_id: status.event_id })
             .or(Account.where(id: EventInvitationHost.where(event_id: status.event_id).select(:target_account_id)))
             .select(:id)
             .reorder(nil)
             .find_in_batches do |followers|
        followers.each do |follower|
          LocalNotificationProducer.call({ receiver_account_id: follower.id, activity_id: status.id, activity_class_name: status.class.name, type: :status })
        end
      end
    elsif status.project
      Account.where(id: ProjectFollower.where(project_id: status.project_id).select(:account_id))
             .or(Account.where(id: ProjectInvitationHost.where(project_id: status.project_id).select(:target_account_id)))
             .where.not(id: status.account_id)
             .select(:id)
             .reorder(nil)
             .find_in_batches do |followers|
        followers.each do |follower|
          LocalNotificationProducer.call({ receiver_account_id: follower.id, activity_id: status.id, activity_class_name: status.class.name, type: :status })
        end
      end
    end
  end

  def deliver_to_self(status)
    # Rails.logger.debug "Delivering status #{status.id} to author"
    # FeedManager.instance.push_to_home(status.account, status) if status.post_type != 'moment'
    # if rand(1..4) % 4 == 0
    #   FeedManager.instance.push_to_moment(status.account, status) if status.post_type == 'moment'
    #   FeedManager.instance.push_to_watch(status.account, status) if status.post_type == 'watch'
    # end
  end

  def without_notify?(status, account)
    status.mentions.where(account_id: account.id).exists? || status.status_tags.where(entity: account).exists?
  end

  def deliver_to_followers(status)
    Rails.logger.debug "Delivering status #{status.id} to followers"

    if status.page && status.post_type != 'moment'
      follower_ids = $redis.zrange("page_like:#{status.page_id}", 0, -1)
      follower_ids.each do |follower|
        UserRedisSearch.index_document('feed', follower, status.id, status.id, 0, status.page_owner_id || status.account_id, nil, 'follow')
        NotificationInsertProducer.call({ status_id: status.id, follower_id: follower, type: :home_page, score: nil, redistribute: false })
      end

    elsif status.group
      members = $redis.zrange("group_member:#{status.group_id}", 0, -1)

      members.each do |member|
        UserRedisSearch.index_document('group_feed', member, status.id, status.id, 0, status.page_owner_id || status.account_id, nil, 'follow')
        UserRedisSearch.index_document('feed', member, status.id, status.id, 0, status.page_owner_id || status.account_id, nil, 'follow')
        NotificationInsertProducer.call({ status_id: status.id, follower_id: member, type: :home_group, score: nil, redistribute: false })
      end

      # if status.group.is_private == false
      #   follower_ids = $redis.zrange("account_friend:#{status.account_id}", 0, -1)

      #   follower_ids.each_with_index do |id, index|
      #     UserRedisSearch.index_document('feed', id, status.id, status.id, 0, status.page_owner_id || status.account_id, nil, 'follow')
      #   end
      # end

    elsif status.event
      follower_ids = $redis.zrange("event_account:#{status.event_id}", 0, -1)
      follower_ids.each do |follower|
        LocalNotificationProducer.call({ receiver_account_id: follower, activity_id: status.id, activity_class_name: status.class.name, type: :status })
      end

    elsif status.project
      follower_ids = $redis.zrange("project_follower:#{status.project_id}", 0, -1)
      follower_ids.each do |follower|
        LocalNotificationProducer.call({ receiver_account_id: follower, activity_id: status.id, activity_class_name: status.class.name, type: :status })
      end

    elsif status.target_account_id != status.account_id
      # LocalNotificationWorker.perform_async(status.target_account.id, status.id, status.class.name, :status)
      LocalNotificationProducer.call({ receiver_account_id: status.target_account.id, activity_id: status.id, activity_class_name: status.class.name, type: :status })
    else
      if status.visibility == 'friend'
        redis_key = 'account_friend'
      elsif status.visibility == 'public'
        redis_key = 'account_follower'
      end
      follower_ids = $redis.zrange("#{redis_key}:#{status.account_id}", 0, -1)

      if status.page_id.nil?
        follower_ids.each_with_index do |id, index|
          UserRedisSearch.index_document('feed', id, status.id, status.id, 0, status.page_owner_id || status.account_id, nil, 'follow')
          NotificationInsertProducer.call({ status_id: status.id, follower_id: id, type: :home_friend, score: nil, redistribute: false })
        end
      end
    end
  end

  def deliver_to_suggestions(status)
    post_type = if status.post_type == 'livestream' && !status.livestream_type.nil?
                  status.livestream_type
                else
                  status.post_type
                end

    Account.where('accounts.id>?', 0).where.not(id: status.account_id).where.not(id: status.account.excluded_from_timeline_account_ids).select(:id).includes(:user).order('users.current_sign_in_at DESC NULLS LAST').limit(1000).find_in_batches do |followers|
      followers.each do |follower|
        SuggestionProducer.call({ entity_id: status.id, follower_id: follower.id, type: post_type })
      end
    end
  end

  def deliver_to_moments(status)
    Rails.logger.debug "Delivering moment #{status.id} to followers"
    # Feed đang theo dõi của moment

    if status.page
      members = $redis.zrange("page_like:#{status.page_id}", 0, -1)
      members.each do |member|
        UserRedisSearch.index_document('moment_feed', member, status.id, status.id, 0, status.page_owner_id || status.account_id, nil, 'follow')
        NotificationInsertProducer.call({ status_id: status.id, follower_id: member, type: :moment, score: nil, redistribute: false })
      end
    elsif status.group
      members = $redis.zrange("group_member:#{status.group_id}", 0, -1)
      members.each do |member|
        UserRedisSearch.index_document('moment_feed', member, status.id, status.id, 0, status.page_owner_id || status.account_id, nil, 'follow')

        NotificationInsertProducer.call({ status_id: status.id, follower_id: member, type: :moment, score: nil, redistribute: false })
      end
    else

      if status.visibility == 'friend'
        redis_key = 'account_friend'
      elsif status.visibility == 'public'
        redis_key = 'account_follower'
      end
      followers = $redis.zrange("#{redis_key}:#{status.account_id}", 0, -1)

      followers.each do |follower|
        UserRedisSearch.index_document('moment_feed', follower, status.id, status.id, 0, status.page_owner_id || status.account_id, nil, 'follow')
        NotificationInsertProducer.call({ status_id: status.id, follower_id: follower, type: :moment, score: nil, redistribute: false })
      end
    end
  end

  def deliver_to_watches(status)
    Rails.logger.debug "Delivering watch #{status.id} to followers"
    if status.page
      members = $redis.zrange("page_like:#{status.page_id}", 0, -1)
      members.each do |member|
        UserRedisSearch.index_document('watch_feed', member, status.id, status.id, 0, status.page_owner_id || status.account_id, nil, 'follow')
        NotificationInsertWorker.perform_async(status.id, member, :watch, nil, false)

        NotificationInsertProducer.call({ status_id: status.id, follower_id: member, type: :watch, score: nil, redistribute: false })
      end
    end
  end

  def deliver_to_livestream(status)
    livestream_type = status.livestream_type || 'livestream'
    Rails.logger.debug "Delivering livestream #{status.id} to followers"
    if status.page
      Account.where(id: status.page.page_likes.select(:account_id)).select(:id).reorder(nil).find_in_batches do |followers|
        followers.each do |follower|
          NotificationInsertProducer.call({ status_id: status.id, follower_id: follower.id, type: :livestream_type })
        end
      end
    else
      status.friend_and_follow_scope.select(:id).reorder(nil).find_in_batches do |followers|
        followers.each do |follower|
          NotificationInsertProducer.call({ status_id: status.id, follower_id: follower.id, type: :livestream_type })
        end
      end
    end
  end

  def deliver_to_lists(status)
    Rails.logger.debug "Delivering status #{status.id} to lists"

    status.account.lists_for_local_distribution.select(:id).reorder(nil).find_in_batches do |lists|
      followers.each do |follower|
        NotificationInsertProducer.call({ status_id: status.id, follower_id: follower.id, type: :list })
      end
    end
  end

  def deliver_to_mentioned_followers(status)
    Rails.logger.debug "Delivering status #{status.id} to limited followers"

    status.mentions.joins(:account).merge(status.friend_and_follow_scope).select(:id, :account_id).reorder(nil).find_in_batches do |mentions|
      followers.each do |follower|
        NotificationInsertProducer.call({ status_id: status.id, follower_id: follower.id, type: :home_friend, score: nil, redistribute: false })
      end
    end
  end

  def render_anonymous_payload(status)
    @payload = InlineRenderer.render(status, nil, :status)
    @payload = Oj.dump(event: :update, payload: @payload)
  end

  def deliver_to_hashtags(status)
    Rails.logger.debug "Delivering status #{status.id} to hashtags"

    status.tags.pluck(:name).each do |hashtag|
      $redis.publish("timeline:hashtag:#{hashtag.mb_chars.downcase}", @payload)
      $redis.publish("timeline:hashtag:#{hashtag.mb_chars.downcase}:local", @payload) if status.local?
    end
  end

  def deliver_to_public(status)
    Rails.logger.debug "Delivering status #{status.id} to public timeline"

    $redis.publish('timeline:public', @payload)
    if status.local?
      $redis.publish('timeline:public:local', @payload)
    else
      $redis.publish('timeline:public:remote', @payload)
    end
  end

  def deliver_to_media(status)
    Rails.logger.debug "Delivering status #{status.id} to media timeline"

    $redis.publish('timeline:public:media', @payload)
    if status.local?
      $redis.publish('timeline:public:local:media', @payload)
    else
      $redis.publish('timeline:public:remote:media', @payload)
    end
  end

  def deliver_to_own_conversation(status)
    AccountConversation.add_status(status.account, status)
  end
end
