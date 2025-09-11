# frozen_string_literal: true

class PageNotificationAdminWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(page_id, activity_id, activity_class_name, notification_type, account_id = nil, data_template = nil)
    page = Page.find(page_id)
    Account.where(id: page.page_accounts.where(role: [:admin, :moderator, :owner]).limit(10).select(:account_id)).select(:id).reorder(nil).find_in_batches do |followers|
      # LocalNotificationWorker.push_bulk(followers) do |follower|
      #   [follower.id, activity_id, activity_class_name, notification_type, account_id, page_id, data_template]
      # end

      followers.each do |follower|
        LocalNotificationProducer.call({ receiver_account_id: follower.id, activity_id: activity_id, activity_class_name: activity_class_name, type: notification_type, from_account_id: account_id, page_owner_id: page_id, data_template: data_template })
      end
    end
  rescue ActiveRecord::RecordNotFound
    true
  end
end
