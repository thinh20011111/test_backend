# frozen_string_literal: true

class DistributionWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(status_id)
    status = Status.find(status_id)

    if status.creator_identity_verified? && status.distribution_status? && status.push_gorse?
      status.push_recommendation
    else
      # FanOutOnWriteService.new.call(status)
    end
  rescue ActiveRecord::RecordNotFound
    true
  end
end
