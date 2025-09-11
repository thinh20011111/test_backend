# frozen_string_literal: true

class HandleApprovedReportStatusWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options queue: 'pull', retry: 3
  def perform(report_id)
    report = Report.find_by!(id: report_id)
    status = Status.find_by(id: report.status_ids.first)
    # status was delete by approved by user
    return if status.nil?
    Report.where(status_ids: report.status_ids).destroy_all
    notification = Notification.find_by!(activity_id: report.id, activity_type: 'Report')
    notification.destroy
    status.discard
    RemovalWorker.perform_async(status.id)
  rescue ActiveRecord::RecordNotFound
    true
  end
end
