# frozen_string_literal: true
class ActivationAccountWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(account_id)
    account = Account.find_by!(id: account_id)
    if account.locked?
      account.update!(locked: false)
    end
  end
end
