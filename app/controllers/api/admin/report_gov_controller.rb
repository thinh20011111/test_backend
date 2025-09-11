# frozen_string_literal: true
class Api::Admin::ReportGovController < Api::BaseController
  
  def create
    if params[:UserName] == 'admin' && params[:PassWord] == 'admin'
      time                    = Time.new(2023, 1, 1, 0, 0, 0).to_formatted_s(:rfc822)
      accesses_count          = Account.pluck(:id).size
      sellers_count           = Product.pluck(:account_id).uniq.size
      new_sellers_count       = Product.where(created_at: time..Time.zone.now).where.not(account_id: Product.where(created_at: Time.zone.at(0)..time).pluck(:account_id).uniq).pluck(:account_id).uniq.size
      products_total          = Product.pluck(:id).size
      new_products_count      = Product.where(created_at: time..Time.zone.now).pluck(:id).size
      transactions_count      = Transaction.pluck(:id).size
      order_success_count     = Order.where(status: :finish).pluck(:id).size
      order_false_count       = Order.where(status: :cancelled).pluck(:id).size
      transaction_value_total = Transaction.sum(:amount)

      render json: {
        "soLuongTruyCap": accesses_count,
        "soNguoiBan": sellers_count,
        "soNguoiBanMoi": new_sellers_count,
        "tongSoSanPham": products_total,
        "soSanPhamMoi": new_products_count,
        "soLuongGiaoDich": transactions_count,
        "tongSoDonHangThanhCong": order_success_count,
        "tongSoDonHangKhongThanhCong": order_false_count,
        "tongGiaTriGiaoDich": transaction_value_total,
      }
    else
      raise Mastodon::NotPermittedError
    end
  end
end
