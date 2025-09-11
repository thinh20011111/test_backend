# frozen_string_literal: true

class GroupNotificationAdminWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(group_id, status_id, notification_type)
    group = Group.find(group_id)
    status = Status.find(status_id)
    Account.where(id: group.group_accounts.where(role: [:admin, :moderator]).select(:account_id)).select(:id).reorder(nil).find_in_batches do |followers|
      # LocalNotificationWorker.push_bulk(followers) do |follower|
      #   [follower.id, status.id, status.class.name, notification_type]
      # end
      followers.each do |follower|
        LocalNotificationProducer.call({ receiver_account_id: follower.id, activity_id: status.id, activity_class_name: status.class.name, type: notification_type })
      end
      # LocalNotificationWorker.new.perform(followers[0].id, status.id, status.class.name, notification_type)
    end
  rescue ActiveRecord::RecordNotFound
    true
  end
end
