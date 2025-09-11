# frozen_string_literal: true

class Scheduler::ClaimWeeklyPageStatistic
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options retry: 2

  def perform
    start_time = 1.week.ago.beginning_of_week
    end_time = 1.week.ago.end_of_week
    time_identity = 1.week.ago.strftime('%G%V').to_i
    Page.where(status: %w(active pending locked)).select(:id, :count_report).find_in_batches(batch_size: 100) do |pages|
      data = []
      pages.each do |page|
        statuses = Status.where(in_reply_to_id: nil, created_at: start_time..end_time, page_owner_id: page.id)
        data << {
          page_id: page.id,
          time_range: :week,
          time_identity: time_identity,
          post_count:  statuses.count,
          interaction_count: Status.where(reblog_of_id: statuses.select(:id)).count +
                             Status.where(in_reply_to_id: statuses.select(:id)).count +
                             Favourite.where(status_id: statuses.select(:id)).count,
          report_count: page.count_report,
        }
      end
      PageStatistic.insert_all(data)
    end
  end
end
