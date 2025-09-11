# frozen_string_literal: true

class EventNotificationAdminWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(event_id, status_id, notification_type)
    event = Event.find(event_id)
    status = Status.find(status_id)

    Account.where.not(id: status.account_id).where(id: EventAccount.where(event_id: event.id).select(:account_id)).select(:id).reorder(nil).find_in_batches do |followers|
      followers.each do |follower|
        # LocalNotificationWorker.perform_async(follower.id, status.id, status.class.name, notification_type)
        LocalNotificationProducer.call({ receiver_account_id: follower.id, activity_id: status.id, activity_class_name: status.class.name, type: notification_type })
      end
    end
  rescue ActiveRecord::RecordNotFound
    true
  end
end
