# == Schema Information
#
# Table name: complains
#
#  id                  :bigint(8)        not null, primary key
#  account_id          :bigint(8)        not null
#  entity_type         :string           not null
#  entity_id           :bigint(8)        not null
#  status              :integer
#  account_approve_id  :bigint(8)
#  note                :text
#  note_admin          :text
#  report_violation_id :bigint(8)
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#
class ComplainReport < ApplicationRecord
  self.table_name = 'complains'
  include Paginable
  include Cacheable
  belongs_to :account
  belongs_to :report_violation
  belongs_to :entity, polymorphic: true, optional: true
  belongs_to :page, foreign_key: 'entity_id', optional: true
  belongs_to :target_account, class_name: 'Account', foreign_key: 'entity_id', optional: true
  belongs_to :event, foreign_key: 'entity_id', optional: true
  belongs_to :group, foreign_key: 'entity_id', optional: true
  belongs_to :course, foreign_key: 'entity_id', optional: true
  belongs_to :recruit, foreign_key: 'entity_id', optional: true
  belongs_to :project, foreign_key: 'entity_id', optional: true
  belongs_to :product, foreign_key: 'entity_id', optional: true
  belongs_to :music, foreign_key: 'entity_id', optional: true
  belongs_to :tag, foreign_key: 'entity_id', optional: true
  belongs_to :account_approve, class_name: 'Account', foreign_key: 'account_approve_id', optional: true
  has_many :complain_attachments, foreign_key: :complain_id, dependent: :destroy
  accepts_nested_attributes_for :complain_attachments
  has_many :media_attachments, through: :complain_attachments, dependent: :destroy
  ALLOWED_ENTITY = %w(
    Account
    Page
    Group
    Event
    Recruit
    Course
    Project
    Product
    Music
    Status
  )
  enum status: [:pending, :approved, :rejected], _suffix: :complain_status
  cache_associated :account_approve,
                   :media_attachments,
                   :page, :group, :account, :music, :event, :recruit, :project,
                   report_violation: [:report_category]
end
