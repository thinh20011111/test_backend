# == Schema Information
#
# Table name: identity_verifications
#
#  id                             :bigint(8)        not null, primary key
#  account_id                     :bigint(8)
#  status                         :string           not null
#  note                           :string
#  identity_card_front_id         :bigint(8)
#  identity_card_back_id          :bigint(8)
#  identity_verification_video_id :bigint(8)
#  created_at                     :datetime         not null
#  updated_at                     :datetime         not null
#  from_account_id                :bigint(8)
#  name                           :string
#  phone_number                   :string
#  account_approve_id             :bigint(8)
#
class IdentityVerification < ApplicationRecord
  include Paginable
  include Cacheable
  include AttachmentLinkedConcern
  include PgSearch::Model
  belongs_to :identity_card_front, class_name: 'MediaAttachment', foreign_key: 'identity_card_front_id', optional: true
  belongs_to :identity_card_back, class_name: 'MediaAttachment', foreign_key: 'identity_card_back_id', optional: true
  belongs_to :identity_verification_video, class_name: 'MediaAttachment', foreign_key: 'identity_verification_video_id', optional: true
  belongs_to :account
  belongs_to :from_account, class_name: 'Account', foreign_key: 'from_account_id', optional: true
  belongs_to :account_approve, class_name: 'Account', foreign_key: 'account_approve_id', optional: true
  validates :identity_card_front_id, presence: true
  validates :identity_card_back_id, presence: true
  validates :identity_verification_video_id, presence: true
  validates :name, presence: true
  validates :phone_number, presence: true
  enum status: {
    pending: 'pending',
    rejected: 'rejected',
    approved: 'approved',
  }

  pg_search_scope :search_by_name, against: :name, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  pg_search_scope :search_by_phone_number, against: :phone_number, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }

  private

  def attachment_linked_media_ids
    [identity_card_front_id, identity_card_back_id, identity_verification_video_id].compact
  end
end
