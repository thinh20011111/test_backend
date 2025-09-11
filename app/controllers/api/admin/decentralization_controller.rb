# frozen_string_literal: true

class Api::Admin::DecentralizationController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :check_staff!

  def index
    @users = User.reorder(id: :desc)
    @users = @users.merge(User.where(moderator: true)).pluck(:account_id) if truthy_param?(:moderator)
    @users = @users.merge(User.where(admin: true)).pluck(:account_id) if truthy_param?(:admin)
    @list_accounts = Account.includes(:user).where(user: { account_id: @users })
    @list_accounts.reorder(id: :desc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id]
    )
    render json: @list_accounts, each_serializer: REST::AccountSerializer
  end

  def add_permission
    if current_account.user.admin?
      if params[:type] == 'moderator'
        @account = User.find_by!(moderator: false, account_id: params[:account_id])
        @account.update!(moderator: true)
      elsif params[:type] == 'admin'
        @account = User.find_by!(admin: false, account_id: params[:account_id])
        @account.update!(admin: true)
      end
      render_empty_success
    else
      raise Mastodon::NotPermittedError
    end
  end

  def destroy_permission
    if current_account.user.admin?
      if params[:type] == 'moderator'
        @account = User.find_by!(moderator: true, account_id: params[:account_id])
        @account.update!(moderator: false)
      elsif params[:type] == 'admin'
        @account = User.find_by!(admin: true, account_id: params[:account_id])
        @account.update!(admin: false)
      end
      render_empty_success
    else
      raise Mastodon::NotPermittedError
    end
  end
end
