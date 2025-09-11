# == Schema Information
#
# Table name: life_events
#
#  id                     :bigint(8)        not null, primary key
#  name                   :string
#  account_id             :bigint(8)
#  partner_id             :bigint(8)
#  life_event_category_id :bigint(8)
#  status_id              :bigint(8)
#  start_date             :date
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  default_media_url      :string
#  school_type            :string
#  icon_url               :string
#  place_id               :bigint(8)
#  page_id                :bigint(8)
#  company                :string
#  position               :string
#  city                   :string
#  description            :string
#  currently              :boolean
#  end_date               :datetime
#  visibility             :integer
#  concentration1         :string
#  concentration2         :string
#  concentration3         :string
#  attended_for           :string
#  degree                 :string
#  graduate               :boolean
#
class LifeEvent < ApplicationRecord
  enum school_type: {
    HIGH_SCHOOL: 'Trường trung học',
    UNIVERSITY: 'Trường đại học',
  }, _suffix: :school_type

  # validates :company, presence: true
  # validates :start_date, presence: true
  # validates :end_date, comparison: { greater_than: :start_date }
  after_update :update_status_updated_at
  def update_status_updated_at
    status.update(updated_at: Time.zone.now)
  end

  belongs_to :status, optional: true
  belongs_to :place, foreign_key: 'place_id', class_name: 'Page', optional: true
  belongs_to :partner, foreign_key: 'partner_id', class_name: 'Account', optional: true
  belongs_to :account
  belongs_to :life_event_category, optional: true
  belongs_to :page, optional: true
  enum visibility: [:public, :friend, :private], _suffix: :visibility
  enum attended_for: {
    colleges: 'Colleges',
    university: 'University',
    graduate_school: 'Graduate School',
  }
end
