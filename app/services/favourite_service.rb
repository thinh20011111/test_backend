# frozen_string_literal: true

class FavouriteService < BaseService
  include Authorization
  include Payloadable

  # Favourite a status and notify remote user
  # @param [Account] account
  # @param [Status] status
  # @return [Favourite]
  def call(account, status, custom_vote_type = 'like', page_id = nil, distribute = true)
    authorize_with account, status, :favourite?
    if page_id
      page = Page.find_by!(id: page_id)
      # if page.page_accounts.where(account_id: account.id, role: :admin).blank?
      #   raise Mastodon::NotPermittedError
      # end
      favourite = Favourite.find_by(status: status, page: page)
    else
      favourite = Favourite.find_by(account: account, status: status, page: nil)
    end

    if favourite.nil?
      # SuggestionPostCategoryWorker.perform_async(account.id, status.id, 'favourite') if distribute
      if page_id
        page = Page.find_by!(id: page_id)
        favourite = Favourite.create!(account: account, status: status, custom_vote_type: custom_vote_type, page: page)
      else
        favourite = Favourite.create!(account: account, status: status, custom_vote_type: custom_vote_type, page: nil)
        # WatchHistory.upsert({ account_id: account.id, status_id: status.id, action_type: 'people_reached' }, unique_by: [:account_id, :status_id, :action_type])
      end
      # if status.post_type == 'livestream'
      #   @payload = Oj.dump(event: :favourite, payload: REST::Notification::FavouriteSerializer.new(favourite))
      #   streaming_redis = Redis.new(REDIS_STREAMING_PARAMS)
      #   streaming_redis.publish("favourite:#{favourite.status_id}", @payload)
      # end
      # return if status.post_type == 'media'
      # page_available = group_available = account_available = true
      # if status.page_id
      #   page_available = status.page.status == 'active'
      # else
      #   group_available = status.group.inactivate_reason.nil? && status.group.status == 'active' if status.group_id
      #   account_available = !(status.account.locked? || status.account.suspended?)
      # end
      # if status.distribution_status? && status.creator_identity_verified? && page_available && group_available && account_available
      # deliver_to_followers(favourite)
      # deliver_to_suggestions(favourite) if %w(moment watch default).include?(status.post_type)
      # suggestion_status(favourite) unless status.page.nil? && status.group.nil?
      # deliver_to_group_accounts(favourite) if status.group?
      # end
      create_notification(favourite)
    else
      favourite.update(custom_vote_type: custom_vote_type)
    end
    # bump_potential_friendship(account, status) if distribute

    favourite
  end

  private

  def create_notification(favourite)
    status = favourite.status

    return if AllowNotificationPost.where(account_id: status.account_id, status_id: status.id, allow: false).exists?

    if status.page_id.present?
      status.page.page_accounts.where.not(account_id: status.account_id).find_each do |page_account|
        LocalNotificationProducer.call({ receiver_account_id: page_account.account_id, activity_id: favourite.id, activity_class_name: favourite.class.name, type: :favourite })
      end
    elsif status.group_id.present?
      status.group.group_accounts.where(role: [:admin, :moderator]).where.not(account_id: status.account_id).find_each do |group_account|
        LocalNotificationProducer.call({ receiver_account_id: group_account.account_id, activity_id: favourite.id, activity_class_name: favourite.class.name, type: :favourite })
      end
    elsif status.event_id.present?
      status.event.event_hosts.each do |event_host|
        LocalNotificationProducer.call({ receiver_account_id: event_host.account_id, activity_id: favourite.id, activity_class_name: favourite.class.name, type: :favourite })
      end
      if status.event.page_owner_id.present?
        status.event.page_owner.page_accounts.not(account_id: status.account_id).find_each do |page_account|
          LocalNotificationProducer.call({ receiver_account_id: page_account.account_id, activity_id: favourite.id, activity_class_name: favourite.class.name, type: :favourite })
        end
      end
    elsif status.project_id.present?
      status.project.project_host.each do |project_host|
        LocalNotificationProducer.call({ receiver_account_id: project_host.account_id, activity_id: favourite.id, activity_class_name: favourite.class.name, type: :favourite })
      end
      if status.project.page_owner_id.present?
        status.project.page_owner.page_accounts.not(account_id: status.account_id).find_each do |page_account|
          LocalNotificationProducer.call({ receiver_account_id: page_account.account_id, activity_id: favourite.id, activity_class_name: favourite.class.name, type: :favourite })
        end
      end
    end

    if status.account.local?
      account_relationships = AccountRelationshipsPresenter.new([status.account_id], favourite.account_id)
      mutual_friend_count = account_relationships.mutual_friend_count[status.account_id] || 0

      if status.account.account_setting&.public_post_notification == 'public' || (status.account.account_setting&.public_post_notification == 'friend_of_friend' && (status.account.friends?(favourite.account_id) || !mutual_friend_count.zero?))
        LocalNotificationProducer.call({ receiver_account_id: status.account_id, activity_id: favourite.id, activity_class_name: favourite.class.name, type: :favourite })
      end
    end
  end

  # def bump_potential_friendship(account, status)
  #   ActivityTracker.increment('activity:interactions')
  #   return if account.following?(status.account_id)
  #   PotentialFriendshipTracker.record(account.id, status.account_id, :favourite)
  # end

  # def build_json(favourite)
  #   Oj.dump(serialize_payload(favourite, ActivityPub::LikeSerializer))
  # end

  # def deliver_to_followers(favourite)
  #   status = favourite.status
  #   status = parent_post_type_media(status) if status.post_type == 'media'

  #   return if status.reply?
  #   return if status.pending_visibility? || status.private_visibility? || status.draft_visibility? || status.scheduled_visibility?
  #   return if status.event_id
  #   return if status.project_id
  #   return if status.page_id && status.page.statuses_count < 5
  #   return if [Status::CATEGORY_DOC_HAI, Status::CATEGORY_UNDISTRIBUTED].include?(status.post_category_id)
  #   # return if status.post_type == 'moment' || status.post_type == 'watch'

  #   Rails.logger.debug "Delivering favourites #{status.id} to followers"

  #   favourite.account.followers_for_local_distribution.where.not(id: status.account_id).select(:id).reorder(nil).find_in_batches do |followers|
  #     FavouriteInsertWorker.push_bulk(followers) do |follower|
  #       [favourite.id, follower.id]
  #     end
  #   end

  #   # Account.where(id: favourite.account.followers_for_local_distribution.select(:id)).or(Account.where(id: status.status_tags.where(silent: false, entity_type: Status.class.name).pluck(:entity_id) + status.active_mentions.pluck(:account_id))).or(Account.where(id: AllowNotificationPost.where(status_id: status.id, allow: true).select(:account_id)))
  #   #        .where.not(id: AllowNotificationPost.where(status_id: status.id, allow: false).select(:account_id))
  #   #        .where.not(id: Notification.where(activity_type: 'Favourite', from_account_id: favourite.account_id).where('created_at > ?', favourite.created_at.utc - Notification::TIME_SPAM.hour).select(:account_id))
  #   #        .select(:id)
  #   #        .reorder(nil)
  #   #        .find_in_batches do |allowers|
  #   #   LocalNotificationWorker.push_bulk(allowers) do |allower|
  #   #     [allower.id, favourite.id, favourite.class.name, 'favourite']
  #   #   end
  #   # end

  #   if status && status&.group&.is_private && status.post_type == 'default'
  #     favourite.account.followers_for_local_distribution.where(id: status.group.accounts.pluck(:id)).select(:id).reorder(nil).find_in_batches do |followers|
  #       # NotificationInsertWorker.push_bulk(followers) do |follower|
  #       #   [status.id, follower.id, 'home_group', '', false]
  #       # end
  #       # NotificationInsertWorker.push_bulk(followers) do |follower|
  #       #   [status.id, follower.id, 'group', '', false]
  #       # end
  #       followers.each do |follower|
  #         NotificationInsertProducer.call({ status_id: status.id, follower_id: follower.id, type: 'home_group' })
  #         NotificationInsertProducer.call({ status_id: status.id, follower_id: follower.id, type: 'group' })
  #       end
  #     end

  #   else
  #     favourite.account.followers_for_local_distribution.select(:id).reorder(nil).find_in_batches do |followers|
  #       if status.post_type == 'default'
  #         # NotificationInsertWorker.push_bulk(followers) do |follower|
  #         #   [status&.id, follower.id, 'home_friend', '', false]
  #         # end
  #         followers.each do |follower|
  #           NotificationInsertProducer.call({ status_id: status.id, follower_id: follower.id, type: 'home_friend' })
  #         end
  #       end
  #     end
  #   end
  # end

  # def deliver_to_suggestions(favourite)
  #   status = favourite.status
  #   return if status.reply?
  #   return if status.account.avatar_id.nil?
  #   return if status.pending_visibility? || status.private_visibility? || status.draft_visibility?
  #   return if status.group_id && status.group.is_private
  #   return if status.project_id || status.event_id || status.course_id
  #   Account.where('accounts.id>?', 0).includes(:user).where.not(id: favourite.account_id).where.not(id: favourite.status.account.excluded_from_timeline_account_ids).select(:id).order('users.current_sign_in_at DESC NULLS LAST').limit(1000).find_in_batches do |followers|
  #     if favourite.status.post_type == 'default'
  #       # NotificationInsertWorker.push_bulk(followers) do |follower|
  #       #   [favourite.status.id, follower.id, 'home_friend', '', false]
  #       # end
  #       followers.each do |follower|
  #         NotificationInsertProducer.call({ status_id: favourite.status.id, follower_id: follower.id, type: 'home_friend', redistribute: false })
  #       end
  #     else
  #       # SuggestWorker.push_bulk(followers) do |follower|
  #       #   [favourite.status.id, follower.id, favourite.status.post_type]
  #       # end
  #       followers.each do |follower|
  #         SuggestionProducer.call({ entity_id: favourite.status.id, follower_id: follower.id, type: favourite.status.post_type })
  #       end
  #     end
  #   end
  # end

  # def suggestion_status(favourite)
  #   status = favourite.status
  #   return if status.reply?
  #   return if status.pending_visibility? || status.private_visibility? || status.draft_visibility?
  #   if status.page &&
  #      !status.page.page_likes.where(account_id: favourite.account_id).exists? &&
  #      !status.page.page_accounts.where(account_id: favourite.account_id).exists? &&
  #      !status.page.page_blocks.where(target_account_id: favourite.account_id).exists? &&
  #      !status.page.block_pages.where(account_id: favourite.account_id).exists?
  #     # SuggestWorker.perform_async(status.page_id, favourite.account_id, 'page', false)
  #     SuggestionProducer.call({ entity_id: status.page_id, follower_id: favourite.account_id, type: 'page', skip_filter: false })

  #   end

  #   if status.group && status.group.is_visible && !status.group.group_accounts.where(account_id: favourite.account_id).exists? && !status.group.group_removed_accounts.where(account_id: favourite.account_id).exists?
  #     # SuggestWorker.perform_async(status.group_id, favourite.account_id, 'group', false)
  #     SuggestionProducer.call({ entity_id: status.group_id, follower_id: favourite.account_id, type: 'group', skip_filter: false })
  #   end
  # end

  # def deliver_to_group_accounts(favourite)
  #   status = favourite.status
  #   return if status.reply?
  #   return if status.pending_visibility? || status.private_visibility? || status.draft_visibility?
  #   status = parent_post_type_media(status) if status.post_type == 'media'
  #   status.group.accounts.select(:id).reorder(nil).find_in_batches do |followers|
  #     # NotificationInsertWorker.push_bulk(followers) do |follower|
  #     #   [status&.id, follower.id, :group, nil]
  #     # end
  #     followers.each do |follower|
  #       NotificationInsertProducer.call({ status_id: status.id, follower_id: follower.id, type: 'group', redistribute: false })
  #     end
  #   end
  # end

  # def parent_post_type_media(status)
  #   return if status.status_media.nil?
  #   status.status_media[0].status
  # end
end
