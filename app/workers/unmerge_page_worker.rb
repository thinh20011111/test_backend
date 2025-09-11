# frozen_string_literal: true

class UnmergePageWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options queue: 'pull'

  def perform(page_id, into_account_id)
    page = Page.find(page_id)
    account = Account.find(into_account_id)
    FeedManager.instance.unmerge_from_page(page, account)
    SuggestionManager.instance.unpush_from_page(page, account)
    UserRedisSearch.block_page(into_account_id, page_id)
  rescue ActiveRecord::RecordNotFound
    true
  end
end
