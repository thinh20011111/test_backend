# frozen_string_literal: true

class Scheduler::ClaimMonthlyPageStatistic
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options retry: 2

  def perform
    start_time = 1.month.ago.beginning_of_month
    end_time = 1.month.ago.end_of_month
    time_identity = 1.month.ago.strftime('%G%m').to_i
    Page.where(status: %w(active pending locked)).select(:id).find_in_batches(batch_size: 100) do |pages|
      data = []
      pages.each do |page|
        data << {
          page_id: page.id,
          time_range: :month,
          time_identity: time_identity,
          new_follow_count: PageFollow.where(page_id: page.id, created_at: start_time..end_time).count,
        }
      end
      PageStatistic.insert_all(data)
    end
  end
end
