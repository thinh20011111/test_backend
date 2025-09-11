# frozen_string_literal: true

class Api::V1::Projects::InvitationsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_project
  before_action :set_target_account, only: [:create]

  def create
    @target_accounts.each do |target_account|
      raise ActiveRecord::RecordNotFound if invitation_not_possible?(target_account)
      raise Mastodon::ValidationError, "#{target_account} Không phải bạn bè của bạn" unless current_account.friends?(target_account)
      raise Mastodon::ValidationError, "Tài khoản #{target_account} đã bị khóa" if target_account.locked?

      @invitation = ProjectInvitation.where(project: @project, account: current_account, status: :pending, target_account: target_account).first_or_initialize
      unless @invitation.persisted?
        @invitation.save
        NotifyService.new.call(@invitation.target_account, :project_invitation, @invitation)
      end
    end
    render_empty_success
  end

  def invitations_respond
    ApplicationRecord.transaction do
      if params[:status] == 'rejected'
        ProjectInvitation.where(project: @project, target_account: current_account, status: :pending).update(status: params[:status])
        render json: { message: 'ok', status: params[:status] }
      elsif params[:status] == 'approved'
        @project_inviation = ProjectInvitation.find_by!(project_id: @project[:id], target_account: current_account)
        @project_follower = ProjectFollower.where(project_id: @project[:id], account_id: current_account.id).first_or_create
        unless @project_follower.persisted?
          @project_follower.save
        end
        @project_inviation.update(status: 'approved')
        LocalNotificationWorker.perform_async(@project_inviation.account_id, @project_inviation.id, @project_inviation.class.name, :accept_project_invitation)
        LocalNotificationProducer.call({ receiver_account_id: @project_inviation.account_id, activity_id: @project_inviation.id, activity_class_name: @project_inviation.class.name, type: :accept_project_invitation })

        render_empty_success
      else
        render json: { message: 'error', error: true }, status: 422
      end
    end
  end

  private

  def set_project
    @project = Project.find(params[:project_id])
  end

  def set_target_account
    @target_accounts = Account.find(project_inviation_params[:target_account_ids])
  end

  def invitation_not_possible?(target_account)
    target_account.nil? || target_account.id == current_account.id || target_account.suspended?
  end

  def project_inviation_params
    params.permit(target_account_ids: [])
  end
end
