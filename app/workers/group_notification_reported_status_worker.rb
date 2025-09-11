# frozen_string_literal: true

class GroupNotificationReportedStatusWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(reported_status_id)
    report = GroupReportedStatus.find(reported_status_id)
    Account.where(id: report.group.group_accounts.where(role: [:admin, :moderator]).where.not(id: report.account_id).select(:account_id)).select(:id).reorder(nil).find_in_batches do |followers|
      # LocalNotificationWorker.push_bulk(followers) do |follower|
      #   [follower.id, report.id, report.class.name, :group_reported_status]
      # end
      followers.each do |follower|
        LocalNotificationProducer.call({ receiver_account_id: follower.id, activity_id: report.id, activity_class_name: report.class.name, type: :group_reported_status })
      end
    end
  rescue ActiveRecord::RecordNotFound
    true
  end
end
