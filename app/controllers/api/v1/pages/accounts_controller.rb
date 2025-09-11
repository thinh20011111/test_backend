# frozen_string_literal: true

class Api::V1::Pages::AccountsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }

  before_action :require_user!
  before_action :set_page

  def index
    authorize @page, :page_account?
    render json: load_accounts, each_serializer: REST::Page::PageAccountSerializer
  end

  def update
    @account = Account.find(params[:id])
    raise Mastodon::ValidationError, 'Không cập nhật quyền cho chính mình' if @account.id == current_account.id
    raise Mastodon::ValidationError, 'Role không hợp lệ' unless %w(owner admin moderator).include?(params[:role])
    raise Mastodon::ValidationError, 'Tài khoản đã đạt tối đa số lượng 25 page có thể làm quản trị viên.' if PageAccount.where(account_id: @account.id).count(:page_id) > 25
    if params[:role] == 'admin'
      authorize @page, :owner_or_admin?
      raise Mastodon::NotPermittedError, 'Không có quyền' if PageAccount.where(page: @page, account: @account, role: :owner).exists?
      PageManagementHistory.create!(account: current_account,
                                    target_account: @account,
                                    description: "Cập nhật [#{@account[:id]}] với tư cách quản trị viên.",
                                    page: @page, payload: params, url: request.original_url, activity_type: 'page_role')
    elsif params[:role] == 'moderator'
      authorize @page, :owner?
      PageManagementHistory.create!(account: current_account,
                                    target_account: @account,
                                    description: "Cập nhật [#{@account[:id]}] với tư cách người kiểm duyệt.",
                                    page: @page, payload: params, url: request.original_url, activity_type: 'page_role')
    elsif params[:role] == 'owner'
      authorize @page, :owner?
      raise Mastodon::ValidationError, 'Chỉ có thể đổi chủ sở hữu Page nội dung' if @page.page_purpose != 'page_content'
      PageManagementHistory.create!(account: current_account,
                                    target_account: @account,
                                    description: "Cập nhật [#{@account[:id]}] với tư cách chủ sở hữu.",
                                    page: @page, payload: params, url: request.original_url, activity_type: 'page_role')
      current_owner = PageAccount.find_by!(page: @page, account: current_account)
      current_owner.update!(role: :admin)
      current_invitation = PageInvitation.where(page: @page, target_account: current_account, status: :approved).first
      current_invitation.update!(role: 'admin') if current_invitation.present?
    end
    @page_account = PageAccount.find_by!(page: @page, account: @account)
    @page_account.update!(role: params[:role])
    @page_invitation = PageInvitation.where(page: @page, target_account: @account, status: :approved).first
    @page_invitation.update(role: params[:role])


    render_empty_success
  end

  def destroy
    @account = Account.find(params[:id])
    @page_account = PageAccount.find_by(page: @page, account: @account)

    if @page_account.present?
      if @page_account[:role] == 'admin'
        authorize @page, :owner?
        PageManagementHistory.create!(account: current_account,
                                      target_account: @account,
                                      description: "Xóa [#{@account[:id]}] với tư cách quản trị viên.",
                                      page: @page, payload: params, url: request.original_url, activity_type: 'page_role')
      elsif @page_account[:role] == 'moderator'
        authorize @page, :owner_or_admin?
        PageManagementHistory.create!(account: current_account,
                                      target_account: @account,
                                      description: "Xóa [#{@account[:id]}] với tư cách người kiểm duyệt.",
                                      page: @page, payload: params, url: request.original_url, activity_type: 'page_role')
      else
        raise Mastodon::ValidationError, 'Thông tin user không hợp lệ'
      end
    end
    @page_account&.destroy!
    @page_invitations = PageInvitation.where(page: @page, target_account: @account)
    @page_invitations&.destroy_all
    render_empty_success
  end

  private

  def set_page
    @page = Page.find(params[:page_id])
  end

  def load_accounts
    page_query = @page.page_accounts.includes(:account).reorder(:account_id)
    page_query = page_query.where(account: Account.search_by_name(params[:keyword])) if params[:keyword]
    page_query.paginate_by_max_id(limit_param(DEFAULT_ACCOUNTS_LIMIT), params[:max_id], params[:since_id], :account_id)
  end
end
