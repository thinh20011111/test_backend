# == Schema Information
#
# Table name: group_activity_logs
#
#  id            :bigint(8)        not null, primary key
#  group_id      :bigint(8)        not null
#  account_id    :bigint(8)        not null
#  partner_id    :bigint(8)
#  entity_type   :string
#  entity_id     :bigint(8)
#  activity_type :string
#  description   :text
#  note          :text
#  payload       :jsonb
#  url           :string
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
class GroupActivityLog < ApplicationRecord
  belongs_to :account
  belongs_to :group
  belongs_to :partner, class_name: 'Account', optional: true
  enum activity_type: {
    content_moderation: 'Content Moderation',
    membership: 'Membership',
    settings: 'Settings',
  }
end
