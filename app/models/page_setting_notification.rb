# == Schema Information
#
# Table name: page_setting_notifications
#
#  id                        :bigint(8)        not null, primary key
#  page_id                   :bigint(8)        not null
#  global_notifications      :boolean          default(TRUE)
#  allow_notifications       :boolean          default(TRUE)
#  allow_sms_notifications   :boolean          default(TRUE)
#  allow_email_notifications :boolean          default(TRUE)
#  new_message               :boolean          default(TRUE)
#  new_page_checkin          :boolean          default(TRUE)
#  new_page_mention          :boolean          default(TRUE)
#  new_page_review           :boolean          default(TRUE)
#  new_post_comment          :boolean          default(TRUE)
#  new_like                  :boolean          default(TRUE)
#  new_like_on_page_post     :boolean          default(TRUE)
#  new_subscribers_to_event  :boolean          default(TRUE)
#  new_followers_of_page     :boolean          default(TRUE)
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#
class PageSettingNotification < ApplicationRecord
  belongs_to :page
end
