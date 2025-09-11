# frozen_string_literal: true

class AccountMomentSuggestionService < BaseService
  # Push a status into home and mentions feeds
  # @param [Status] status
  def call(account)
    return if account.suspended?
    return if account.locked?
    return if account.user.confirmed_at.blank?
    return unless account.user.approved
    return if account.account_stat.moments_count < 30
    deliver_to_accounts(account)
  end

  private

  def deliver_to_accounts(account)
    Rails.logger.debug "Delivering suggestion account moment #{account.id} to account"
    data = Account.where.not(id: Friendship.where(account: account).pluck(:account_id) + exclude_account_ids_for).includes(:user).order('users.current_sign_in_at DESC NULLS LAST').limit(1000).select(:id).reorder(nil)
    data.find_in_batches do |followers|
      # SuggestWorker.push_bulk(followers) do |follower|
      #   [account.id, follower.id, 'account_moment']
      # end
      followers.each do |follower|
        SuggestionProducer.call({ entity_id: account.id, follower_id: follower.id, type: 'account_moment' })
      end
    end
  end

  def exclude_account_ids_for
    Account.where('id < ?', 0).pluck(:id)
  end
end
