# frozen_string_literal: true

class FriendshipSuggestionService < BaseService
  def call(friendship)
    # return if friendship.banner_id.nil?
    # return if friendship.users_going_count < 5
    # return if friendship.description.nil?
    deliver_to_accounts(friendship)
  end

  private

  def deliver_to_accounts(friendship)
    Rails.logger.debug "Delivering suggestion friendship #{friendship.id} to account"
    friends = friendship.followers_for_local_distribution.select(:id).reorder(nil)
    Account.where.not(id: friends + exclude_account_ids_for).select(:id).includes(:user).order('users.current_sign_in_at DESC NULLS LAST').limit(1000).find_in_batches do |accounts|
      # SuggestWorker.push_bulk(accounts) do |account|
      #   [friendship.id, account.id, 'friendship']
      # end
      accounts.each do |follower|
        SuggestionProducer.call({ entity_id: friendship.id, follower_id: follower.id, type: 'friendship' })
      end
      # SuggestWorker.new.perform(friendship.id, "108521694699177144", 'friendship')
    end
  end

  def exclude_account_ids_for
    Account.where('id < ?', 0).pluck(:id)
  end
end
