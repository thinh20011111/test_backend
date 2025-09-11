# == Schema Information
#
# Table name: event_pages
#
#  id         :bigint(8)        not null, primary key
#  event_id   :bigint(8)        not null
#  page_id    :bigint(8)        not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class EventPage < ApplicationRecord
  validates :page_id, uniqueness: { scope: :event_id }
  belongs_to :event
  belongs_to :page
end
