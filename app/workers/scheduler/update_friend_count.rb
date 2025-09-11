# frozen_string_literal: true

class Scheduler::UpdateFriendCount
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options retry: 0

  def perform
    account_stats = AccountStat.order(id: :desc)
    account_stats&.each do |account_stat|
      tmp = Friendship.where(account_id: account_stat.account_id).count
      account_stat.update(friends_count: tmp)
    end
  end
end
