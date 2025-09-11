# frozen_string_literal: true

class DistributeCommentService < BaseService
  # Push a status into home and mentions feeds
  # @param [Status] status
  def call(status)
    raise Mastodon::RaceConditionError if status.visibility.nil?
    return unless status.reply?
    parent = status.thread&.thread || status.thread
    return if parent.nil?
    return if parent.private_visibility?
    return if parent.draft_visibility?
    return if parent.pending_visibility?
    return if parent.page_id && (parent.page.nil? || parent.page.status != 'active')
    return if parent.group_id && (parent.group.nil? || !parent.group.inactivate_reason.nil? || parent.group.status != 'active')
    return if parent.page_owner_id.nil? && (parent.account.nil? || parent.account.locked? || parent.account.suspended?)
    return if [Status::CATEGORY_DOC_HAI, Status::CATEGORY_UNDISTRIBUTED].include?(status.post_category_id)

    spam_comment = Status.where(account_id: status.account_id, in_reply_to_id: status.in_reply_to_id)
                         .where('statuses.created_at > ?', status.created_at - Notification::TIME_SPAM.hour)
                         .includes(:status_tags)
                         .where(status_tags: { id: nil })
                         .where.not(id: status.id).exists?

    @check_notification = !spam_comment || status.status_tags.present?

    return unless @check_notification

    deliver_to_follow_parent(status)
    return if parent.project_id
    return if parent.event_id

    deliver_to_followers(status) if @check_notification
    deliver_to_suggestions(parent) if %w(moment watch).include?(parent.post_type)
    suggestion_status(status)
    deliver_to_group_accounts(status) if status.group?
  end

  private

  def deliver_to_follow_parent(status)
    grandparent = status.thread&.thread || status.thread
    parent = status.thread
    parent = parent_post_type_media(parent) if parent.post_type == 'media'

    account_relationships = AccountRelationshipsPresenter.new([parent.account_id], status.account_id)
    mutual_friend_count = account_relationships.mutual_friend_count[parent.account_id] || 0

    if @check_notification && !status.status_tags.where(entity: parent.account).exists? && !AllowNotificationPost.where(status_id: grandparent.id, allow: false, account_id: parent.account_id).exists? && (parent.account.account_setting&.public_post_notification == 'public' || (parent.account.account_setting&.public_post_notification == 'friend_of_friend' && (parent.account.friends?(status.account_id) || !mutual_friend_count.zero?)))
      # LocalNotificationWorker.new.perform(parent.account_id, status.id, status.class.name, :comment)
      LocalNotificationProducer.call({ receiver_account_id: parent.account_id, activity_id: status.id, activity_class_name: status.class.name, type: :comment })
    end
  end

  def deliver_to_followers(status)
    Rails.logger.debug "Delivering comment #{status.id} to followers"
    parent = status.thread&.thread || status.thread
    parent = parent_post_type_media(parent) if parent.post_type == 'media'
    Account.where(id: status.friend_and_follow_scope.select(:id)).or(Account.where(id: parent.status_tags.where(silent: false, entity_type: Status.class.name).pluck(:entity_id) + parent.active_mentions.pluck(:account_id))).or(Account.where(id: AllowNotificationPost.where(status_id: parent.id, allow: true).select(:account_id)))
           .where.not(id: AllowNotificationPost.where(status_id: status.in_reply_to_id, allow: false).select(:account_id))
           .where.not(id: status.status_tags.select(:entity_id))
           .where.not(id: parent.account_id)
           .select(:id)
           .reorder(nil)
           .find_in_batches do |followers|
      # NotificationInsertWorker.push_bulk(followers) do |follower|
      #   [status.id, follower.id, :comment]
      # end

      followers.each do |follower|
        NotificationInsertProducer.call({ status_id: status.id, follower_id: follower.id, type: :comment })
      end
    end

    parent.account_favourites.where.not(id: status.friend_and_follow_scope.select(:id)).reorder(nil).find_in_batches do |followers|
      # NotificationInsertWorker.push_bulk(followers) do |follower|
      #   [parent.id, follower.id, :home, Mastodon::Snowflake.id_at(Time.now.utc.to_i), true]
      # end
      followers.each do |follower|
        NotificationInsertProducer.call({ status_id: parent.id, follower_id: follower.id, type: :home, score: Mastodon::Snowflake.id_at(Time.now.utc.to_i), redistribute: true })
      end
    end

    if parent&.group&.is_private
      status.friend_and_follow_scope.where(id: parent.group.accounts.pluck(:id)).select(:id).reorder(nil).find_in_batches do |followers|
        # NotificationInsertWorker.push_bulk(followers) do |follower|
        #   [parent&.id, follower.id, :home, nil, true]
        # end
        followers.each do |follower|
          NotificationInsertProducer.call({ status_id: parent.id, follower_id: follower.id, type: :home, score: nil, redistribute: true })
        end
      end
    else
      status.friend_and_follow_scope.select(:id).reorder(nil).find_in_batches do |followers|
        # NotificationInsertWorker.push_bulk(followers) do |follower|
        #   [parent&.id, follower.id, :home, nil, true]
        # end
        # NotificationInsertWorker.push_bulk(followers) do |follower|
        #   [parent&.id, follower.id, :friend, nil, true]
        # end
        followers.each do |follower|
          NotificationInsertProducer.call({ status_id: parent.id, follower_id: follower.id, type: :home, score: nil, redistribute: true })
          NotificationInsertProducer.call({ status_id: parent.id, follower_id: follower.id, type: :friend, score: nil, redistribute: true })
        end
      end
    end
  end

  def deliver_to_suggestions(status)
    Account.where('accounts.id>?', 0).where.not(id: status.account.excluded_from_timeline_account_ids).select(:id).includes(:user).order('users.current_sign_in_at DESC NULLS LAST').limit(1000).find_in_batches do |followers|
      # SuggestWorker.push_bulk(followers) do |follower|
      #   [status.id, follower.id, status.post_type]
      # end
      followers.each do |follower|
        SuggestionProducer.call({ entity_id: status.id, follower_id: follower.id, type: status.post_type })
      end
    end
  end

  def deliver_to_group_accounts(status)
    Rails.logger.debug "Delivering status #{status.id} to group account"
    parent = status.thread&.thread || status.thread
    parent = parent_post_type_media(parent) if parent.post_type == 'media'

    parent.group.accounts.select(:id).reorder(nil).find_in_batches do |followers|
      # NotificationInsertWorker.push_bulk(followers) do |follower|
      #   [parent&.id, follower.id, :group, Mastodon::Snowflake.id_at(Time.now.utc.to_i)]
      # end
      followers.each do |follower|
        NotificationInsertProducer.call({ status_id: parent.id, follower_id: follower.id, type: :group, score: Mastodon::Snowflake.id_at(Time.now.utc.to_i) })
      end
    end
  end

  def parent_post_type_media(status)
    return if status.status_media.nil?
    status.status_media.status
  end

  def suggestion_status(status)
    parent = status.thread&.thread || status.thread
    parent = parent_post_type_media(parent) if parent.post_type == 'media'
    if parent.page && !parent.page.page_likes.where(account_id: status.account_id).exists? && !parent.page.page_accounts.where(account_id: status.account_id).exists? && !parent.page.page_blocks.where(account_id: status.account_id).exists?
      # SuggestWorker.perform_async(parent.page_id, status.account_id, 'page', true)

      SuggestionProducer.call({ entity_id: parent.page_id, follower_id: status.account_id, type: 'page', skip_filter: true })

    end

    if parent.group && !parent.group.group_accounts.where(account_id: status.account_id).exists? && !parent.group.group_removed_accounts.where(account_id: status.account_id).exists?
      # SuggestWorker.new.perform(parent.group_id, status.account_id, 'group', true)
      SuggestionProducer.call({ entity_id: parent.group_id, follower_id: status.account_id, type: 'group', skip_filter: true })
    end
  end
end
