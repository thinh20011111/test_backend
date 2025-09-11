# == Schema Information
#
# Table name: page_identity_verifications
#
#  id                       :bigint(8)        not null, primary key
#  account_id               :bigint(8)
#  page_id                  :bigint(8)
#  status                   :string           not null
#  note                     :string
#  tax_code                 :string
#  company                  :string
#  business_registration_id :bigint(8)
#  from_account_id          :bigint(8)
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_approve_id       :bigint(8)
#
class PageIdentityVerification < ApplicationRecord
  include Paginable
  include Cacheable
  include AttachmentLinkedConcern

  validates :page_id, presence: true
  validates :account_id, presence: true
  validates :business_registration_id, presence: true

  belongs_to :account
  belongs_to :page
  belongs_to :business_registration, class_name: 'MediaAttachment', foreign_key: 'business_registration_id'
  belongs_to :from_account, class_name: 'Account', foreign_key: 'from_account_id', optional: true
  belongs_to :account_approve, class_name: 'Account', foreign_key: 'account_approve_id', optional: true
  enum status: {
    pending: 'pending',
    rejected: 'rejected',
    approved: 'approved',
  }

  private

  def attachment_linked_media_ids
    [business_registration_id].compact
  end
end
