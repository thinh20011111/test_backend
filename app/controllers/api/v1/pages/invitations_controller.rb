# frozen_string_literal: true

class Api::V1::Pages::InvitationsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }

  before_action :require_user!
  before_action :set_page
  before_action :set_target_account, only: [:create]

  def index
    render json: load_accounts, each_serializer: REST::Page::PageInvitationSerializer
  end

  def create
    raise ActiveRecord::RecordNotFound if invitation_not_possible?
    raise Mastodon::ValidationError, "#{@target_account.id} Không phải bạn bè của bạn" unless current_account.friends?(@target_account)
    raise Mastodon::ValidationError, "Tài khoản #{@target_account.id} đã bị khóa" if @target_account.locked?
    raise Mastodon::ValidationError, "Tài khoản #{@target_account.id} đã có trong PageAccount" if PageAccount.where(page: @page, account: @target_account).exists?
    raise Mastodon::ValidationError, 'Không có quyền' if can_not_invite?
    @invitation = PageInvitation.where(page_invitation_params.merge(page: @page, account: current_account, status: :pending)).first_or_create
    if page_invitation_params[:role] == 'admin'
      # LocalNotificationWorker.perform_async(@invitation.target_account_id, @invitation.id, @invitation.class.name, :admin_page_invitation)
      LocalNotificationProducer.call({ receiver_account_id: @invitation.target_account_id, activity_id: @invitation.id, activity_class_name: @invitation.class.name, type: :admin_page_invitation })
    elsif page_invitation_params[:role] == 'moderator'
      # LocalNotificationWorker.perform_async(@invitation.target_account_id, @invitation.id, @invitation.class.name, :moderator_page_invitation)
      LocalNotificationProducer.call({ receiver_account_id: @invitation.target_account_id, activity_id: @invitation.id, activity_class_name: @invitation.class.name, type: :moderator_page_invitation })
    end
    render json: @invitation, serializer: REST::Page::PageInvitationSerializer
  end

  def invitations_respond
    if params[:type] == 'rejected'
      PageInvitation.where(page: @page, target_account: current_account, status: :pending).update(status: params[:type])
      render json: { message: 'ok', type: params[:type] }
    elsif params[:type] == 'approved'
      @page_invitation = PageInvitation.find_by!(page: @page, target_account: current_account, status: :pending)
      invitation_role = @page_invitation[:role]
      admin_page_count = PageAccount.where(account_id: current_account.id, role: %w(owner admin moderator)).count(:page_id)
      raise Mastodon::ValidationError, 'Tài khoản của bạn đã đạt tối đa số lượng 25 page có thể làm quản trị viên.' if admin_page_count >= 25
      if invitation_role == 'admin'
        role_text = 'quản trị viên'
        noti_type = :accept_admin_page_invitation
      elsif invitation_role == 'moderator'
        role_text = 'người kiểm duyệt'
        noti_type = :accept_moderator_page_invitation
      end
      ApplicationRecord.transaction do
        @page_account = PageAccount.where(page: @page, account: current_account).first_or_create
        @page_account.update(role: invitation_role, added_by_id: @page_invitation[:account_id])
        @page_invitation.update(status: params[:type])
        PageInvitation.where(page: @page, target_account: current_account, status: :pending).update(status: params[:type])
        if %w(admin moderator).include?(invitation_role)
          PageManagementHistory.create!(account: @page_invitation.account,
                                        target_account: @current_account,
                                        description: "Thêm [#{current_user.account_id}] làm #{role_text}.",
                                        page: @page, payload: params, url: request.original_url, activity_type: 'page_role')
          # LocalNotificationWorker.perform_async(@page_invitation.account_id, @page_invitation.id, @page_invitation.class.name, noti_type)
          LocalNotificationProducer.call({ receiver_account_id: @page_invitation.account_id, activity_id: @page_invitation.id, activity_class_name: @page_invitation.class.name, type: noti_type })
        end
      end
      render json: { message: 'ok', type: params[:type] }
    else
      render json: { message: 'error', error: true }, status: 422
    end
  end

  def update
    authorize @page, :page_admin?
    @account = Account.find(params[:id])
    @invitation = PageInvitation.find_by(page: @page, target_account: @account, status: :pending)
    @invitation.update!(page_invitation_params)
    render json: @invitation, serializer: REST::Page::PageInvitationSerializer
  end

  def destroy
    authorize @page, :page_admin?
    @account = Account.find(params[:id])
    @invitation = PageInvitation.find_by(page: @page, target_account: @account, status: :pending)
    @invitation.destroy!
    render json: @invitation, serializer: REST::Page::PageInvitationSerializer
  end

  private

  def set_page
    @page = Page.find(params[:page_id])
  end

  def set_target_account
    @target_account = Account.find(page_invitation_params[:target_account_id])
  end

  def invitation_not_possible?
    @target_account.nil? || @target_account.id == current_account.id || @target_account.suspended?
  end

  def page_invitation_params
    params.permit(:role, :target_account_id)
  end

  def load_accounts
    page_query = @page.page_invitations.reorder(:account_id).where.not(status: :rejected)
    page_query.paginate_by_max_id(limit_param(DEFAULT_ACCOUNTS_LIMIT), params[:max_id], params[:since_id], :account_id)
  end

  def can_not_invite?
    page_account = PageAccount.where(page: @page, account: current_account).first
    page_account.nil? || page_account.role == 'moderator' || !%w(admin moderator).include?(params[:role])
  end
end
