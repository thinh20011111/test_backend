# frozen_string_literal: true

module VoucherInteractions
  extend ActiveSupport::Concern

  class_methods do
    def saved_voucher(voucher_ids, account_id)
      follow_mapping(MyVoucher.where(voucher_id: voucher_ids, account: account_id), :voucher_id)
    end

    def host_voucher(voucher_ids, account_id)
      follow_mapping(Voucher.where(id: voucher_ids, account: account_id), :id)
    end

    private

    def follow_mapping(query, field)
      query.pluck(field).index_with(true)
    end
  end
end
