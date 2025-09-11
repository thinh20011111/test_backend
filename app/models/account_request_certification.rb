# == Schema Information
#
# Table name: account_request_certifications
#
#  id                 :bigint(8)        not null, primary key
#  account_id         :bigint(8)
#  description        :text             not null
#  status             :string           not null
#  staff_id           :bigint(8)
#  note               :string
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  account_approve_id :bigint(8)
#
class AccountRequestCertification < ApplicationRecord
    include Paginable

    belongs_to :account
    belongs_to :staff, class_name: 'Account', optional: true
    belongs_to :account_approve, class_name: 'Account', foreign_key: 'account_approve_id', optional: true

    enum status: {
        pending: 'pending',
        rejected: 'rejected',
        approved: 'approved',
      }
end
