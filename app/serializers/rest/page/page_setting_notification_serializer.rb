# frozen_string_literal: true

class REST::Page::PageSettingNotificationSerializer < ActiveModel::Serializer
  attributes :global_notifications, :allow_notifications, :allow_email_notifications, :allow_sms_notifications,
             :new_message, :new_page_checkin, :new_page_mention, :new_page_review, :new_post_comment,
             :new_like, :new_like_on_page_post, :new_subscribers_to_event, :new_followers_of_page
end
