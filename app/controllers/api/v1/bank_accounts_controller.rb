# frozen_string_literal: true
class Api::V1::BankAccountsController < Api::BaseController
  include Authorization
  include RoutingHelper
  before_action :require_user!
  before_action :set_bank_acount, only: [:show, :update, :destroy]

  def index
    @bank_acounts = BankAccount.where(account_id: current_account.id).order(id: :asc)
    @bank_acounts = @bank_acounts.merge(BankAccount.where(bank_acount_category_id: params[:bank_type])) if params[:bank_type]
    @bank_acounts = @bank_acounts.merge(BankAccount.where(bank_acount_category_id: params[:status])) if params[:status]
    @bank_acounts = @bank_acounts.merge(BankAccount.search_by_title(params[:q])) if params[:q]

    @bank_acounts = cache_collection(@bank_acounts, BankAccount, [:account, :bank, :bank_branch])
    render json: @bank_acounts, adapter: :json, each_serializer: REST::Marketplace::BankAccountSerializer,
           root: 'data', meta: { total: @bank_acounts.count }
  end

  def show
    render json: @bank_account, serializer: REST::Marketplace::BankAccountSerializer
  end

  def create
    validate_input_params!
    if BankAccount.where(account_id: current_account.id).size > 10
      raise Mastodon::ValidationError, 'Chỉ có thể thêm tối đa 10 tài khoản ngân hàng'
    end

    if BankAccount.where(bank_acount_params.except(:default).merge(account_id: current_account.id)).exists?
      raise Mastodon::ValidationError, 'Tài khoản ngân hàng đã tồn tại'
    end

    account_id = current_account.id

    if bank_acount_params[:default]
      BankAccount.where(account_id: account_id)&.update_all(default: false)
    end

    @bank_acounts = BankAccount.create!(bank_acount_params.merge(account_id: account_id, status: :pending))

    if BankAccount.where(account_id: account_id).pluck(:id).size == 1
      @bank_acounts.update!(default: true)
    end
    render json: @bank_acounts, serializer: REST::Marketplace::BankAccountSerializer
  end

  def bank_lists
    @bank_lists = Bank.all.order(bank_name: :asc)
    @bank_lists = @bank_lists.merge(Bank.search_by_title(params[:q])) if params[:q]
    @bank_lists = cache_collection(@bank_lists, Bank)
    render json: @bank_lists
  end

  def bank_branches_lists
    @bank_branches_lists = BankBranch.where(bank_id: params[:bank_id]).order(branch_name: :asc)
    @bank_branches_lists = @bank_branches_lists.merge(BankBranch.search_by_title(params[:q])) if params[:q]
    @bank_branches_lists = cache_collection(@bank_branches_lists, BankBranch)
    render json: @bank_branches_lists
  end

  def update
    unless @bank_account.account_id == current_account.id
      raise Mastodon::NotPermittedError
    end
    validate_input_params!
    if bank_acount_params[:default]
      BankAccount.where(account_id: current_account.id, default: true).update_all(default: false, updated_at: Time.zone.now)
    end
    @bank_account.update(bank_acount_params)

    render json: @bank_account, serializer: REST::Marketplace::BankAccountSerializer
  end

  def destroy
    unless @bank_account.account_id == current_account.id
      raise Mastodon::NotPermittedError
    end

    if @bank_account.default
      raise Mastodon::ValidationError, 'Không thể xóa tài khoản mặc định'
    end
    @bank_account.destroy!
    render_empty_success
  end

  def bank_acount_category
    @bank_acount_categories = cache_collection_paginated_by_id(BankAccountCategory.all,
                                                               BankAccount,
                                                               limit_param(DEFAULT_STATUSES_LIMIT),
                                                               params_slice(:max_id, :since_id, :min_id, :offset))

    render json: @bank_acount_categories, each_serializer: REST::Marketplace::BankAccountCategorySerializer
  end

  private

  def bank_acount_params
    params.permit(
      :title,
      :identity_verification_number,
      :bank_id,
      :bank_type,
      :bank_branch_id,
      :bank_account_number,
      :full_name_in_bank,
      :default
    )
  end

  def set_bank_acount
    @bank_account = BankAccount.find_by!(id: params[:id], account_id: current_account.id)
  end

  def validate_input_params!
    @bank = Bank.find_by!(id: params[:bank_id])
    branches = @bank.bank_branches.pluck(:id)
    unless branches.include?(params[:bank_branch_id].to_i)
      raise Mastodon::ValidationError, 'Chi nhánh ngân hàng không hợp lệ'
    end

    if @bank.valid_lengths.present? && !@bank.valid_lengths.include?(params[:bank_account_number].size)
      raise Mastodon::ValidationError, 'Số tài khoản không hợp lệ'
    end
  end
end
