# frozen_string_literal: true

class REST::Marketplace::BankAccountSerializer < ActiveModel::Serializer
  attributes :id, :title, :identity_verification_number, :bank_type, :bank_account_number,
             :full_name_in_bank, :default, :status, :created_at, :updated_at

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :bank
  belongs_to :bank_branch

  def id
    object.id.to_s
  end
end
