# frozen_string_literal: true

class RedistributeService < BaseService
  # Push a status into home and mentions feeds
  # @param [Status] status
  def call(status, options = {})
    @status = status
    raise Mastodon::RaceConditionError if status.visibility.nil?
    return if status.reply?
    return if status.private_visibility?
    return if status.draft_visibility?
    return if status.pending_visibility?
    return if status.event_id
    return if status.post_type == 'event_banner'
    return if status.project_id
    return if status.page_id && (status.page.nil? || status.page.status != 'active')
    return if status.group_id && (status.group.nil? || !status.group.inactivate_reason.nil? || status.group.status != 'active')
    return if status.page_owner_id.nil? && (status.account.nil? || status.account.locked? || status.account.suspended?)
    @score = options[:score]
    deliver_to_self(status) if status.account.local?
    deliver_to_followers(status)
    deliver_to_group_accounts(status) unless status.group_id.nil?
    deliver_to_lists(status)
    deliver_to_related_account(status)
  end

  private

  def deliver_to_self(status)
    Rails.logger.debug "Delivering status #{status.id} to author"

    FeedManager.instance.push_to_home(status.account, status, @score, :home_friend) if status.post_type != 'moment' && status.page_id.nil?
  end

  def deliver_to_followers(status)
    Rails.logger.debug "Delivering status #{status.id} to followers"

    if status.page
      Account.where(id: status.page.page_follows.pluck(:account_id)).select(:id).reorder(nil).find_in_batches do |followers|
        # NotificationInsertWorker.push_bulk(followers) do |follower|
        #   [status.id, follower.id, :home, @score]
        # end
        followers.each do |follower|
          NotificationInsertProducer.call({ status_id: status.id, follower_id: follower.id, type: :home, score: @score })
        end
      end
    elsif status.group
      status.group.accounts.where.not(id: status.account_id).select(:id).reorder(nil).find_in_batches do |followers|
        # NotificationInsertWorker.push_bulk(followers) do |follower|
        #   [status.id, follower.id, :home, @score]
        # end
        followers.each do |follower|
          NotificationInsertProducer.call({ status_id: status.id, follower_id: follower.id, type: :home, score: @score })
        end
      end
      unless status.group.is_private
        status.friend_and_follow_scope.where.not(id: status.group.accounts.pluck(:id)).select(:id).reorder(nil).find_in_batches do |followers|
          # NotificationInsertWorker.push_bulk(followers) do |follower|
          #   [status.id, follower.id, :home, @score]
          # end
          followers.each do |follower|
            NotificationInsertProducer.call({ status_id: status.id, follower_id: follower.id, type: :home, score: @score })
          end
        end
      end

    else
      scope.select(:id).reorder(nil).find_in_batches do |followers|
        # NotificationInsertWorker.push_bulk(followers) do |follower|
        #   [status.id, follower.id, :home, @score]
        # end
        followers.each do |follower|
          NotificationInsertProducer.call({ status_id: status.id, follower_id: follower.id, type: :home, score: @score })
        end
      end
    end
  end

  def deliver_to_group_accounts(status)
    status.group.accounts.select(:id).reorder(nil).find_in_batches do |followers|
      # NotificationInsertWorker.push_bulk(followers) do |follower|
      #   [status.id, follower.id, :group, @score]
      # end
      followers.each do |follower|
        NotificationInsertProducer.call({ status_id: status.id, follower_id: follower.id, type: :group, score: @score })
      end
    end
  end

  def deliver_to_suggestions(status)
    Account.where('accounts.id>?', 0).where.not(id: status.account.excluded_from_timeline_account_ids).select(:id).includes(:user).order('users.current_sign_in_at DESC NULLS LAST').limit(1000).find_in_batches do |followers|
      # SuggestWorker.push_bulk(followers) do |follower|
      #   [status.id, follower.id, status.post_type, @score]
      # end
      followers.each do |follower|
        SuggestionProducer.call({ entity_id: status.id, follower_id: follower.id, type: status.post_type, score: @score })
      end
    end
  end

  def deliver_to_lists(status)
    Rails.logger.debug "Delivering status #{status.id} to lists"

    status.account.lists_for_local_distribution.select(:id).reorder(nil).find_in_batches do |lists|
      # NotificationInsertWorker.push_bulk(lists) do |list|
      #   [status.id, list.id, :list]
      # end
      lists.each do |follower|
        NotificationInsertProducer.call({ status_id: status.id, follower_id: follower.id, type: :list, score: @score })
      end
    end
  end

  def deliver_to_related_account(status)
    Account.where(id: status.favourites.pluck(:id) + status.replies.pluck(:account_id) + status.mentions.pluck(:account_id) + status.status_tags.pluck(:account_id)).select(:id).reorder(nil).find_in_batches do |followers|
      # NotificationInsertWorker.push_bulk(followers) do |follower|
      #   [status.id, follower.id, :friend, @score]
      # end
      followers.each do |follower|
        NotificationInsertProducer.call({ status_id: status.id, follower_id: follower.id, type: :friend, score: @score })
      end
    end
  end

  def related_account_ids
    @status.favourites.pluck(:account_id) + @status.replies.pluck(:account_id) + @status.mentions.pluck(:account_id) + @status.status_tags.pluck(:account_id)
  end
end
