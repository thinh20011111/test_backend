# frozen_string_literal: true

class BlockWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(account_id, target_account_id)
    account = Account.find(account_id)
    target_account = Account.find(target_account_id)
    AfterBlockService.new.call(account, target_account)
    AfterBlockService.new.call(target_account, account)
  end
end
