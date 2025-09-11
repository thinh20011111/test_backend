# == Schema Information
#
# Table name: event_groups
#
#  id         :bigint(8)        not null, primary key
#  event_id   :bigint(8)        not null
#  group_id   :bigint(8)        not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class EventGroup < ApplicationRecord
  validates :group_id, uniqueness: { scope: :event_id }
  belongs_to :event
  belongs_to :group
end
