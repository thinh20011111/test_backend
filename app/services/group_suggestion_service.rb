# frozen_string_literal: true

class GroupSuggestionService < BaseService
  # Push a status into home and mentions feeds
  # @param [Status] status
  def call(group)
    return unless group.is_visible
    return unless group.inactivate_reason.nil?
    return if group.status == 'locked'
    return if group.banner_id.nil?
    return if group.member_count < 50
    return if group.description.nil?
    deliver_to_accounts(group)
  end

  private

  def deliver_to_accounts(group)
    Rails.logger.debug "Delivering suggestion group #{group.id} to account"
    Account.where.not(id: group.accounts.pluck(:id) + group.removed_accounts.pluck(:account_id) + exclude_account_ids_for).includes(:user).order('users.current_sign_in_at DESC NULLS LAST').limit(1000).reorder(nil).find_in_batches do |followers|
      # SuggestWorker.push_bulk(followers) do |follower|
      #   [group.id, follower.id, 'group']
      # end
      followers.each do |follower|
        SuggestionProducer.call({ entity_id: group.id, follower_id: follower.id, type: 'group' })
      end
    end
  end

  def exclude_account_ids_for
    Account.where('id < ?', 0).pluck(:id)
  end
end
