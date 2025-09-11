# frozen_string_literal: true

class DistributeNewAccountWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options queue: 'suggestion'

  def perform(account_id, block = false)
    SuggestionManager.instance.distribute_new_user(account_id, block)
  rescue ActiveRecord::RecordNotFound
    true
  end
end
