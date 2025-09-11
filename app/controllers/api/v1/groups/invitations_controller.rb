# frozen_string_literal: true

class Api::V1::Groups::InvitationsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :read, :'read:groups' }, only: [:show]
  before_action -> { doorkeeper_authorize! :write, :'write:groups' }, except: [:show]

  before_action :require_user!
  before_action :set_group
  before_action :set_target_account, only: [:create]

  def index
    authorize @group, :allow_if_is_group_admin_or_moderator?
    @invitation = load_invitations.paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :account_id
    )

    render json: @invitation, each_serializer: REST::GroupInvitationSerializer, root: 'data', meta: { total: load_invitations.count }
  end

  def create
    authorize @group, :is_locked?

    @target_accounts.each do |target_account|
      @group_join_request = @group.group_join_requests.where(account: target_account, status: :pending).first
      if @group_join_request.present?
        @group_join_request.update!(status: :approved)
        @group.group_accounts.create({ account: target_account, role: 'member', follow: true })
      else
        raise ActiveRecord::RecordNotFound if invitation_not_possible?(target_account)
        if params[:role] && params[:role] != 'member' && !group_member?(target_account)
          raise Mastodon::ValidationError, 'Not member group.'
        end
        raise Mastodon::ValidationError, "#{target_account} Không phải bạn bè của bạn" if params[:role] && params[:role] == 'member' && !current_account.friends?(target_account)
        raise Mastodon::ValidationError, "Tài khoản #{target_account} đã bị khóa" if target_account.locked?
        @group_account = GroupAccount.find_by(group: @group, account: target_account)
        if group_invitation_params[:role].nil?
          group_invitation_params[:role] = group_invitation_params.merge(role: :member)
        else
          @group_account_by_role = GroupAccount.where(group: @group, account: target_account).where(role: group_invitation_params[:role]).first
          raise ActiveRecord::RecordInvalid if @group_account_by_role.present? && @group_account.present?
        end
      end
    end
    role = group_invitation_params[:role]
    role ||= 'member'
    @target_accounts.each do |target_account|
      @invitation = GroupInvitation.where(role: role, group: @group, target_account: target_account, account: current_account, status: :pending).first_or_initialize
      next if @invitation.persisted?
      @invitation.save
      if role == 'member'
        @invitation.update(status: :approved) if group_member?(target_account)
        NotifyService.new.call(@invitation.target_account, :group_invitation, @invitation)
      elsif role == 'moderator'
        NotifyService.new.call(@invitation.target_account, :moderator_group_invitation_host, @invitation)
      else
        NotifyService.new.call(@invitation.target_account, :group_invitation_host, @invitation)
      end
    end
    render_empty_success
  end

  def respond_to_invitation
    ApplicationRecord.transaction do
      if params[:type] == 'rejected'
        @group_invitation = GroupInvitation.find_by(group: @group, target_account: current_account, status: :pending)
        if @group_invitation.nil?
          render json: { message: 'Lời mời đã hết hạn' }
          return
        else
          GroupInvitation.where(group: @group, target_account: current_account).destroy_all
          render json: @group, serializer: REST::GroupRelationshipSerializer, relationships: GroupRelationshipsPresenter.new([@group[:id]], current_user.account_id)
        end
      elsif params[:type] == 'approved'
        group_count = GroupAccount.where(account_id: current_account.id).count(:group_id)
        if group_count >= 5000
          raise Mastodon::ValidationError, 'Tài khoản của bạn đã đạt tối đa số lượng 5000 nhóm có thể tham gia.'
        end
        @group_invitation = GroupInvitation.find_by(group: @group, target_account: current_account, status: :pending)
        if @group_invitation.nil?
          render json: { message: 'Lời mời đã hết hạn' }
          return
        else
          if @group_invitation[:role] == 'member'
            receiver_account_id, activity_id = nil, activity_class_name = nil, type = nil,
            GroupAccount.create!(group: @group, account: current_account, write_permissions: false, role: @group_invitation[:role], added_by_id: @group_invitation[:account_id])
            # LocalNotificationWorker.perform_async(@group_invitation.account_id, @group_invitation.id, @group_invitation.class.name, 'accept_group_invitation')
            LocalNotificationProducer.call({ receiver_account_id: @group_invitation.account_id, activity_id: @group_invitation.id, activity_class_name: @group_invitation.class.name, type: :accept_group_invitation })
          else
            @group_account = GroupAccount.where(group: @group, account: current_account).first
            if @group_account.nil?
              @group_account = GroupAccount.create(group: @group, account: current_account, write_permissions: true)
            end
            @group_account.update(role: @group_invitation[:role], added_by_id: @group_invitation[:account_id])
            notification_type = if @group_invitation[:role] == 'admin'
                                  :accept_group_invitation_host
                                else
                                  :accept_moderator_group_invitation_host
                                end
            # LocalNotificationWorker.perform_async(@group_invitation.account_id, @group_invitation.id, @group_invitation.class.name, notification_type)
            LocalNotificationProducer.call({ receiver_account_id: @group_invitation.account_id, activity_id: @group_invitation.id, activity_class_name: @group_invitation.class.name, type: notification_type })
          end
          @group_invitation.update(status: params[:type])
          GroupInvitation.where(group: @group, target_account: current_account, status: :pending).update(status: params[:type])
        end
        render json: @group, serializer: REST::GroupSerializer, group_relationships: GroupRelationshipsPresenter.new([@group[:id]], current_user.account_id)
      else
        render json: { message: 'error', error: true }, status: 422
      end
    end
  end

  def destroy
    authorize @group, :allow_if_is_group_admin_or_moderator?
    @invitation = @group.group_invitations.find(params[:id])
    @invitation.destroy!
    render_empty_success
  end

  private

  def load_invitations
    scope = @group.group_invitations.reorder(id: :desc)
    scope = scope.where(role: params[:role]) if params[:role]
    scope
  end

  def set_group
    @group = Group.find(params[:group_id])
  end

  def set_target_account
    @target_accounts = Account.find(group_invitation_params[:target_account_ids])
  end

  def invitation_not_possible?(target_account)
    target_account.nil? || target_account.id == current_account.id || target_account.suspended?
  end

  def group_member?(target_account)
    @group.group_accounts.where(account_id: target_account.id).exists?
  end

  def group_invitation_params
    params.permit(:role, target_account_ids: [])
  end
end
