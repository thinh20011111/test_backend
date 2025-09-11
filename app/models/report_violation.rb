# == Schema Information
#
# Table name: report_violations
#
#  id                      :bigint(8)        not null, primary key
#  entity_id               :bigint(8)
#  entity_type             :string
#  report_category_id      :bigint(8)        not null
#  report_violation_status :integer          default("pending")
#  note                    :text
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  account_id              :bigint(8)
#  note_admin              :string
#  account_approve_id      :bigint(8)
#
class ReportViolation < ApplicationRecord
  include Paginable
  include Cacheable
  include PgSearch::Model
  belongs_to :report_category
  belongs_to :account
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
  belongs_to :comment, foreign_key: 'entity_id', optional: true
  belongs_to :tag, foreign_key: 'entity_id', optional: true
  belongs_to :account_approve, class_name: 'Account', foreign_key: 'account_approve_id', optional: true
  has_many :report_violation_attachments
  has_many :complains, class_name: 'ComplainReport', foreign_key: 'report_violation_id', dependent: :destroy
  accepts_nested_attributes_for :report_violation_attachments
  has_many :media_attachments, through: :report_violation_attachments
  enum report_violation_status: [:pending, :approved, :rejected], _suffix: :report_violation_status
  pg_search_scope :search_by_title, associated_against: {
    recruit: :title,
    project: :title,
    music: :name,
  }, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  validates :entity_id, presence: true
  cache_associated :account_approve, :report_category,
                   :media_attachments,
                   :page, :group, :account, :music, :event, :recruit, :project,
                   account: [:avatar_media]
end
