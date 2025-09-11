# == Schema Information
#
# Table name: bank_accounts
#
#  id                           :bigint(8)        not null, primary key
#  account_id                   :bigint(8)
#  title                        :string           not null
#  identity_verification_number :string           not null
#  bank_id                      :bigint(8)        not null
#  bank_type                    :string           not null
#  bank_branch_id               :bigint(8)        not null
#  bank_account_number          :string           not null
#  full_name_in_bank            :string           not null
#  default                      :boolean
#  status                       :string
#  created_at                   :datetime         not null
#  updated_at                   :datetime         not null
#
class BankAccount < ApplicationRecord
  include Paginable
  include Cacheable
  include PgSearch::Model
  pg_search_scope :search_by_title, against: :title, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  belongs_to :account, optional: true
  belongs_to :bank, optional: true
  belongs_to :bank_branch, optional: true
  enum status: {
    pending: 'pending',
    checked: 'checked',
  }

  enum bank_type: {
    credit_debit_card: 'credit_debit_card',
    bank_account: 'bank_account',
  }
  STRING_STYPE = /[a-z0-9_]+([a-z0-9_\.-]+[a-z0-9_]+)?/i
  validates :title, length: { maximum: 64 }
  validate :valid_identity_verification_number
  validate :valid_full_name_in_bank
  validates :bank_account_number, uniqueness: { scope: :identity_verification_number }
  validates :title, uniqueness: { scope: :identity_verification_number }

  private

  def valid_identity_verification_number
    unless identity_verification_number =~ /\A\d+\z/
      raise Mastodon::ValidationError, 'Số CMND hoặc CCCD không hợp lệ'
    end
  end

  def valid_full_name_in_bank
    unless full_name_in_bank =~ /\A[A-Za-z\s]+\z/
      raise Mastodon::ValidationError, 'Tên chủ tài khoản không hợp lệ'
    end
  end
end
