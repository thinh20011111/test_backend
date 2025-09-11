# frozen_string_literal: true

class ProjectNotificationAdminWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(project_id, status_id, notification_type)
    project = Project.find(project_id)
    status = Status.find(status_id)

    Account.where(id: ProjectFollower.where(project_id: project.id).select(:account_id)).select(:id).reorder(nil).find_in_batches do |followers|
      # followers.each do |follower|
      #   LocalNotificationWorker.perform_async(follower.id, status.id, status.class.name, notification_type)
      # end
      followers.each do |follower|
        LocalNotificationProducer.call({ receiver_account_id: follower.id, activity_id: status.id, activity_class_name: status.class.name, type: notification_type })
      end
    end
  rescue ActiveRecord::RecordNotFound
    true
  end
end
