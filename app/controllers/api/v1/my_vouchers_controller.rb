# frozen_string_literal: true
class Api::V1::MyVouchersController < Api::BaseController
  include Authorization
  include RoutingHelper
  before_action :require_user!

  def index
    @list_voucher = cache_collection_paginated_by_id(load_my_vouchers,
                                                     Voucher,
                                                     limit_param(DEFAULT_STATUSES_LIMIT),
                                                     params_slice(:max_id, :since_id, :min_id, :offset))
    render json: @list_voucher, adapter: :json, each_serializer: REST::Marketplace::VoucherSerializer,
           root: 'data', meta: { total: load_my_vouchers.count }
  end

  def create
    @voucher = Voucher.find_by!(code: params[:voucher_code])
    if @voucher.end_time < Time.zone.now
      raise Mastodon::ValidationError, 'Mã giảm giá đã hết hạn'
    end
    @my_voucher = MyVoucher.create!(account: current_account, voucher: @voucher)
    render_empty_success
  end

  def destroy
    if params[:voucher_id].present?
      @my_voucher = MyVoucher.find_by(account: current_account, voucher_id: params[:voucher_id])
    else
      @my_voucher = MyVoucher.find_by(account: current_account, id: params[:id])
    end
    @my_voucher.destroy!
    render_empty_success
  end

  private

  def load_my_vouchers
    cached_my_vouchers
  end

  def cached_my_vouchers
    @vouchers = Voucher.where(id: MyVoucher.where(account_id: current_account.id).pluck(:id)).order(id: :desc)
    @vouchers = @vouchers.merge(Voucher.where(page_id: params[:page_id])) if params[:page_id].present?
    @vouchers = @vouchers.merge(Voucher.where(voucher_type: params[:voucher_type])) if params[:voucher_type].present?
    @vouchers = @vouchers.merge(Voucher.search_by_title(params[:q])) if params[:q].present?

    if params[:time].present? && params[:time] == 'past'
      @vouchers = @vouchers.merge(Voucher.where(end_time: Time.zone.at(0)..Time.zone.now))
    elsif params[:time].present? && params[:time] == 'upcoming'
      @vouchers = @vouchers.merge(Voucher.where(start_time: Time.zone.now..DateTime::Infinity.new))
    elsif params[:time].present? && params[:time] == 'now'
      @vouchers = @vouchers.merge(Voucher.where(start_time: Time.zone.at(0)..Time.zone.now, end_time: Time.zone.now..DateTime::Infinity.new))
    end
    @vouchers
  end
end
