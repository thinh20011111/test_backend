# frozen_string_literal: true

class Scheduler::Trends::ReviewNotificationsScheduler
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options retry: 0

  def perform
    Trends.request_review!
  end
end
