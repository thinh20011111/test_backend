# frozen_string_literal: true

class PageSuggestionService < BaseService
  # Push a status into home and mentions feeds
  # @param [Status] status
  def call(page)
    return if page.banner_id.nil?
    return if page.avatar_id.nil?
    return if page.like_count < 5
    return if page.description.nil?
    return if page.status != 'active'
    deliver_to_accounts(page)
  end

  private

  def deliver_to_accounts(page)
    Rails.logger.debug "Delivering suggestion page #{page.id} to account"
    Account.where.not(id: page.page_likes.select(:account_id))
           .where.not(id: page.page_follows.select(:account_id))
           .where.not(id: page.page_accounts.select(:account_id))
           .where.not(id: exclude_account_ids_for)
           .where.not(id: page.page_blocks.select(:target_account_id))
           .where.not(id: page.block_pages.select(:account_id))
           .select(:id).includes(:user)
           .order('users.current_sign_in_at DESC NULLS LAST').limit(1000).find_in_batches do |followers|
      # SuggestWorker.push_bulk(followers) do |follower|
      #   [page.id, follower.id, 'page']
      # end
      followers.each do |follower|
        SuggestionProducer.call({ entity_id: page.id, follower_id: follower.id, type: 'page' })
      end
      # SuggestWorker.new.perform(page.id, "107571209132606786", 'page')
    end
  end

  def exclude_account_ids_for
    Account.where('id < ?', 0).pluck(:id)
  end
end
