# frozen_string_literal: true

class Api::V1::Pages::InvitationFollowsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_page
  before_action :set_target_account, only: [:create]

  def create
    @target_accounts.each do |target_account|
      raise ActiveRecord::RecordNotFound if invitation_not_possible(target_account)
      raise Mastodon::ValidationError, 'Account followed or liked page.' if check_exist(target_account)
    end
    @target_accounts.each do |target_account|
      @invitation = PageInvitationFollow.where(page_invitation_params.merge(target_account: target_account, page: @page, account: current_account, status: :pending)).first_or_create!
      # LocalNotificationWorker.perform_async(@invitation.target_account_id, @invitation.id, @invitation.class.name, :page_invitation_follow)
      LocalNotificationProducer.call({ receiver_account_id: @invitation.target_account_id, activity_id: @invitation.id, activity_class_name: @invitation.class.name, type: :page_invitation_follow })
    end

    render_empty_success
  end

  def show
    @invitation = load_page_invitations.paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :account_id
    )

    render json: @invitation, each_serializer: REST::Page::PageInvitationFollowSerializer, root: 'data', meta: { total: load_page_invitations.count }
  end

  def invitation_follows_respond
    ApplicationRecord.transaction do
      if params[:type] == 'rejected'
        PageInvitationFollow.where(page: @page, target_account: current_account, status: :pending).update(status: params[:type])
        render json: { message: 'ok', type: params[:type] }
      elsif params[:type] == 'approved'
        @page_invitation = PageInvitationFollow.find_by!(page: @page, target_account: current_account, status: :pending)
        FollowPageService.new.call(current_account, @page)
        if @page_invitation[:invitation_type] == 'like'
          PageLike.where(page: @page, account: current_account).first_or_create
        end
        @page_invitation.update(status: params[:type])
        PageInvitationFollow.where(page: @page, target_account: current_account, status: :pending).update(status: params[:type])
        # LocalNotificationWorker.perform_async(@page_invitation.account_id, @page_invitation.id, @page_invitation.class.name, :accept_page_invitation_follow)
        LocalNotificationProducer.call({ receiver_account_id: @page_invitation.account_id, activity_id: @page_invitation.id, activity_class_name: @page_invitation.class.name, type: :accept_page_invitation_follow })
        render json: { message: 'ok', type: params[:type] }
      else
        render json: { message: 'error', error: true }, status: 422
      end
    end
  end

  private

  def set_page
    @page = Page.find(params[:page_id])
  end

  def set_target_account
    @target_accounts = Account.find(params[:target_account_ids])
  end

  def invitation_not_possible(target_account)
    target_account.nil? || target_account.id == current_account.id || target_account.suspended?
  end

  def check_exist(target_account)
    if params[:invitation_type] == 'like'
      PageLike.where(page: @page, account: target_account).first
    else
      PageFollow.where(page: @page, account: target_account).first
    end
  end

  def page_invitation_params
    params.permit(:invitation_type)
  end

  def load_page_invitations
    @page.page_invitation_follows.where(account: current_account).includes([:account, :target_account]).reorder(:id)
  end
end
