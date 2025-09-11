# frozen_string_literal: true

class Api::V1::Events::InvitationsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_event
  before_action :set_target_account, only: [:create]

  def create
    @target_accounts.each do |target_account|
      raise ActiveRecord::RecordNotFound if invitation_not_possible?(target_account)
      raise Mastodon::ValidationError, "#{target_account} Không phải bạn bè của bạn" unless current_account.friends?(target_account)
      raise Mastodon::ValidationError, "Tài khoản #{target_account} đã bị khóa" if target_account.locked?
    end
    @target_accounts.each do |target_account|
      @invitation = EventInvitation.where(event: @event, account: current_account, status: :pending, target_account: target_account).first_or_initialize
      unless @invitation.persisted?
        @invitation.save
        NotifyService.new.call(@invitation.target_account, :event_invitation, @invitation)
      end
    end

    render_empty_success
  end

  def invitations_respond
    ApplicationRecord.transaction do
      if params[:status] == 'rejected'
        EventInvitation.where(event: @event, target_account: current_account, status: :pending).update(status: params[:type])
        render json: { message: 'Từ chối sự kiên thành công. ', type: params[:type] }
      elsif params[:status]
        @event_account = EventAccount.where(event: @event, account: current_account).first
        if @event_account
          @event_account.update(status: params[:status])
        else
          @event_invitation = EventInvitation.find_by!(event: @event, target_account: current_account)
          @event_account = EventAccount.where(event: @event, account: current_account, status: params[:status]).first_or_create
          @event_account.update(status: params[:status], added_by_id: @event_invitation[:account_id])
          if params[:status] == 'maybe'
            # LocalNotificationWorker.perform_async(@event_invitation.account_id, @event_invitation.id, @event_invitation.class.name, :accept_event_invitation)
            LocalNotificationProducer.call({ receiver_account_id: @event_invitation.account_id, activity_id: @event_invitation.id, activity_class_name: @event_invitation.class.name, type: :accept_event_invitation })
          else
            # LocalNotificationWorker.perform_async(@event_invitation.account_id, @event_invitation.id, @event_invitation.class.name, :accept_follow_event_invitation)
            LocalNotificationProducer.call({ receiver_account_id: @event_invitation.account_id, activity_id: @event_invitation.id, activity_class_name: @event_invitation.class.name, type: :accept_follow_event_invitation })
          end
        end
        EventInvitation.where(event: @event, target_account: current_account).update_all(status: 'approved')
        Rails.cache.delete_matched("event_relationship:#{current_account.id}:#{@event.id}")
        render json: { message: 'Đã quan tâm sự kiện. ', 'status': @event_account[:status] }
      else
        render json: { message: 'error', error: true }, status: 422
      end
    end
  end

  private

  def set_event
    @event = Event.find(params[:event_id])
  end

  def set_target_account
    @target_accounts = Account.find(event_invitation_params[:target_account_ids])
  end

  def invitation_not_possible?(target_account)
    target_account.nil? || target_account.id == current_account.id || target_account.suspended?
  end

  def event_invitation_params
    params.permit(target_account_ids: [])
  end
end
