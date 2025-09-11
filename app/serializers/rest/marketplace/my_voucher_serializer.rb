# frozen_string_literal: true

class REST::Marketplace::MyVoucherSerializer < ActiveModel::Serializer
  attributes :id, :account_id, :created_at, :updated_at

  belongs_to :voucher, serializer: REST::Marketplace::VoucherSerializer
  def id
    object.id.to_s
  end

  def account_id
    object.account_id.to_s
  end
end
