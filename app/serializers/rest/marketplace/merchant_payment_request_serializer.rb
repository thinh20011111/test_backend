# frozen_string_literal: true

class REST::Marketplace::MerchantPaymentRequestSerializer < ActiveModel::Serializer
  attributes :id, :account_id, :type_request, :status, :amount, :description, :created_at, :updated_at

  def id
    object.id.to_s
  end

  def account_id
    object.id.to_s
  end
end
