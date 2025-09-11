# frozen_string_literal: true

class Scheduler::PgheroScheduler
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options retry: 0

  def perform
    PgHero.capture_space_stats
  end
end
