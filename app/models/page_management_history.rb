# == Schema Information
#
# Table name: page_management_histories
#
#  id                :bigint(8)        not null, primary key
#  page_id           :bigint(8)        not null
#  account_id        :bigint(8)        not null
#  target_account_id :bigint(8)
#  activity_type     :string
#  description       :text
#  payload           :jsonb
#  url               :string
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
class PageManagementHistory < ApplicationRecord
  belongs_to :account
  belongs_to :page
  belongs_to :target_account, class_name: 'Account', optional: true
  enum activity_type: {
    page_info: 'Page info',
    page_role: 'Page roles',
    page_group: 'Group',
  }
end
