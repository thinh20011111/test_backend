# == Schema Information
#
# Table name: status_tags
#
#  id              :bigint(8)        not null, primary key
#  status_id       :bigint(8)        not null
#  entity_id       :bigint(8)
#  entity_type     :string
#  silent          :boolean          default(FALSE)
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  account_id      :bigint(8)
#  position        :string
#  mentions_status :string           default("pending")
#
class StatusTag < ApplicationRecord
  belongs_to :status
  belongs_to :account
  belongs_to :entity, polymorphic: true
  belongs_to :page, foreign_key: 'activity_id', optional: true
  belongs_to :group, foreign_key: 'activity_id', optional: true
  belongs_to :account_tag, foreign_key: 'activity_id', optional: true
  has_one :notification, as: :activity, dependent: :destroy

  after_update :update_status_updated_at
  def update_status_updated_at
    status.update(updated_at: Time.zone.now)
  end

  scope :active, -> { where(mentions_status: 'approved') }
  scope :silent, -> { where(mentions_status: 'rejected') }

  def active?
    !silent?
  end

  enum mentions_status: {
    pending: 'pending',
    rejected: 'rejected',
    approved: 'approved',
  }
end
