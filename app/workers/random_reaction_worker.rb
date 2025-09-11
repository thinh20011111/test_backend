# frozen_string_literal: true

class RandomReactionWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options queue: 'suggestion'

  def perform(status_id)
    list_accounts = [
      'hoanghonghak4@gmail.com',
      'hoanghonganhk4@gmail.com',
      'maitam202020@gmail.com',
      'honganh97661477@gmail.com',
      'ngocanh12334556@gmail.com',
      'emsomanagerhd@gmail.com',
      'hungnguyen10121311@gmail.com',
      'hungnguyen610a2@gmail.com',
      'testeremso@gmail.com',
      'testeremso2@gmail.com',
      'testeremso3@gmail.com',
      'testeremso4@gmail.com',
      'testeremso05@gmail.com',
      'testeremso6@gmail.com',
      'sn5589154@gmail.com',
      'tranhienthi147@gmail.com',
      's1456a2@gmail.com',
      'pnnh1311@gmail.com',
      'hungnguyensama1311@gmail.com',
      'tranmanhhung20012002@gmail.com',
      'emsotester3@gmail.com',
      'testeremso8@gmail.com',
      'testeremso11@gmail.com',
      'testeremso12@gmail.com',
      'testeremso03@gmail.com',
    ]
    status = Status.find(status_id)
    return true if (status.group_id && status.group.is_private) || ScheduledStatus.where(status_id: status_id).exists?
    account_ids = Account.includes(:user).where(user: { email: list_accounts })
                         .where.not(id: status&.account&.excluded_from_timeline_account_ids)
                         .without_suspended.without_locked
                         .order(Arel.sql('RANDOM()')).limit(Random.rand(3..list_accounts.count)).pluck(:account_id)
    account_ids.each do |account_id|
      # Generate a random interval between 1 and 10 minutes (in seconds)
      random_interval = rand(1..5) * 60
      reactions = %w(like love wow yay)
      # Schedule the job to be performed at the random interval from now
      perform_at_time = Time.now + random_interval
      FavouriteWorker.perform_at(perform_at_time, status_id, account_id, reactions.sample, false)
    end
  rescue ActiveRecord::RecordNotFound
    true
  end
end
