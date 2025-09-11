# frozen_string_literal: true

class RemovalRecruitDistributionWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(recruit_id)
    recruit = Recruit.find(recruit_id)
    if recruit.due_date < Time.current
      timeline_key = 'suggestion:recruit'
      $redis.zrem(timeline_key, recruit_id)
    end
  rescue ActiveRecord::RecordNotFound
    true
  end
end
