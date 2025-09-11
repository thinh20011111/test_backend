# frozen_string_literal: true

class Api::V1::Events::InvitationHostsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }

  before_action :require_user!
  before_action :set_event
  before_action :set_target_account, only: [:create]

  def invitations_respond
    ApplicationRecord.transaction do
      if params[:type] == 'rejected'
        @event_invitation = EventInvitationHost.find_by(event: @event, target_account: current_account)
        if @event_invitation.nil?
          render json: { message: 'Lời mời đã hết hạn' }
          return
        else
          EventInvitationHost.where(event: @event, target_account: current_account, status: :pending).update(status: params[:type])
          render json: { message: 'Từ chối sự kiên thành công. ', type: params[:type] }
        end
      else
        @event_account_going = EventAccount.where(event: @event, account: current_account).first
        @event_account = EventHost.where(event: @event, account: current_account).first
        @event_invitation = EventInvitationHost.find_by(event: @event, target_account: current_account)
        if @event_invitation.nil?
          render json: { message: 'Lời mời đã hết hạn' }
          return
        else
          if @event_account.nil?
            @event_account = EventHost.where(event: @event, account: current_account).first_or_create!
          end
          if @event_account_going
            @event_account_going.update(status: 'going')
          else
            @event_account_going = EventAccount.create(status: 'going', event: @event, account: current_account)
          end
          EventInvitationHost.where(event: @event, target_account: current_account, status: :pending).update(status: 'approved')
          # LocalNotificationWorker.perform_async(@event_invitation.account_id, @event_invitation.id, @event_invitation.class.name, :accept_event_invitation_host)
          LocalNotificationProducer.call({ receiver_account_id: @event_invitation.account_id, activity_id: @event_invitation.id, activity_class_name: @@event_invitation.class.name, type: :accept_event_invitation_host })
          render json: { message: 'Đã đồng ý làm đồng tổ chức sự kiện. ', 'status': @event_account[:status] }
        end
      end
    end
    Distribution.where(entity_id: @event.id, account_id: current_account).destroy_all
  end

  def show
    @invitation = load_event_invitation_hosts.paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :account_id
    )

    render json: @invitation, each_serializer: REST::Event::EventInvitationHostSerializer, root: 'data', meta: { total: load_event_invitation_hosts.count }
  end

  private

  def set_event
    @event = Event.find(params[:event_id])
  end

  def load_event_invitation_hosts
    scope = @event.event_invitation_hosts.includes([:target_account]).reorder(:id)
    scope = scope.where(status: params[:status]) if params[:status]
    scope
  end
end
