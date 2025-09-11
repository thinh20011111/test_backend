# frozen_string_literal: true

class Api::V1::Recruits::InvitationsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_recruit
  before_action :set_target_account, only: [:create]

  def create
    @target_accounts.each do |target_account|
      raise ActiveRecord::RecordNotFound if invitation_not_possible?(target_account)
      raise Mastodon::ValidationError, "#{target_account} Không phải bạn bè của bạn" unless current_account.friends?(target_account)
      raise Mastodon::ValidationError, "Tài khoản #{target_account} đã khóa" if target_account.locked?
      @invitation = RecruitInvitation.where(recruit: @recruit, account: current_account, status: :pending, target_account: target_account).first_or_initialize
      unless @invitation.persisted?
        @invitation.save
        NotifyService.new.call(@invitation.target_account, :recruit_invitation, @invitation)
      end
    end
    render_empty_success
  end

  def invitations_respond
    ApplicationRecord.transaction do
      if params[:status] == 'rejected'
        RecruitInvitation.where(recruit: @recruit, target_account: current_account, status: :pending).update(status: params[:type])
        render json: { message: 'ok', type: params[:type] }
      elsif params[:status] == 'approved'
        @recruit_inviation = RecruitInvitation.find_by!(recruit_id: @recruit[:id], target_account: current_account)
        @recruit_follower = RecruitFollower.where(recruit_id: @recruit[:id], account_id: current_account.id).first_or_initialize
        unless @recruit_follower.persisted?
          @recruit_follower.save
          # LocalNotificationWorker.perform_async(@recruit_inviation.account_id, @recruit_inviation.id, @recruit_inviation.class.name, :accept_recruit_invitation)
          LocalNotificationProducer.call({ receiver_account_id: @recruit_inviation.account_id, activity_id: @recruit_inviation.id, activity_class_name: @recruit_inviation.class.name, type: :accept_recruit_invitation })
        end
        @recruit_inviation.update(status: 'approved')
        render_empty_success
      else
        render json: { message: 'error', error: true }, status: 422
      end
    end
  end

  private

  def set_recruit
    @recruit = Recruit.find(params[:recruit_id])
  end

  def set_target_account
    @target_accounts = Account.find(recruit_inviation_params[:target_account_ids])
  end

  def invitation_not_possible?(target_account)
    target_account.nil? || target_account.id == current_account.id || target_account.suspended?
  end

  def recruit_inviation_params
    params.permit(target_account_ids: [])
  end
end
