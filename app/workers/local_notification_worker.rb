# frozen_string_literal: true

class LocalNotificationWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  sidekiq_options queue: 'push'

  def perform(receiver_account_id, activity_id = nil, activity_class_name = nil, type = nil, from_account_id = nil, page_owner_id = nil, data_template = nil)
    if activity_id.nil? && activity_class_name.nil?
      activity = Mention.find(receiver_account_id)
      receiver = activity.account
    else
      receiver = Account.find(receiver_account_id)
      activity = if (%w(notification_template update_delivery_address) +
                     Notification::PAYMENT_TYPES + Notification::COURSE_TYPES +
                     Notification::ORDER_TYPES + Notification::PRODUCT_TYPES +
                     Notification::CAMPAIGN_TYPES + Notification::COMPLAIN_TYPES +
                     Notification::BRAND_TYPES + Notification::REFUND_REQUEST_TYPES +
                     Notification::COMPLAIN_REPORT_MK_TYPES).include?(type.to_s)
                   activity_id
                 else
                   activity_class_name.constantize.find(activity_id)
                 end
    end

    # Ensure data_template values are strings if it's a hash
    if data_template.is_a?(Hash)
      data_template = data_template.transform_values(&:to_s)
    end

    NotifyService.new.call(receiver, type || activity_class_name.underscore, activity, from_account_id, activity_class_name, page_owner_id, data_template)
  rescue ActiveRecord::RecordNotFound
    true
  end
end
