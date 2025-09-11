# frozen_string_literal: true

class FavouriteWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options queue: 'suggestion'

  def perform(status_id, account_id, reaction_type, distribute = true)
    status = Status.find(status_id)
    account = Account.find(account_id)
    FavouriteService.new.call(account, status, reaction_type, nil, distribute)
  rescue ActiveRecord::RecordNotFound
    true
  rescue Mastodon::NotPermittedError
    true
  end
end
