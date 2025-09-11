# frozen_string_literal: true

class Api::V1::Events::AccountsController < Api::BaseController
  include Authorization
  include Redisable

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_event

  def show
    @accounts = load_accounts
    render json: @accounts, each_serializer: REST::Event::EventAccountSerializer
  end

  def create
    @event_account = EventAccount.where(event: @event, account: current_account).first
    timeline_key = "suggestion:event:#{current_account.id}"
    redis.zrem(timeline_key, @event.id)
    if params[:status].blank?
      @event_account&.destroy!
      Rails.cache.delete_matched("event_relationship:#{current_account.id}:#{@event.id}")
      render_empty_success
    else
      if @event_account
        @event_account.update(event_invitation_params)
      else
        @event_account = EventAccount.create(event_invitation_params.merge(event: @event, account: current_account))
      end
      EventInvitation.where(event: @event, target_account: current_account).update_all(status: 'approved')
      render json: @event_account, serializer: REST::Event::EventAccountSerializer
    end
  end

  private

  def set_event
    @event = Event.find(params[:event_id])
  end

  def event_invitation_params
    params.permit(:status)
  end

  def load_accounts
    event_accounts = @event.event_accounts.order(id: :desc)
    event_accounts = event_accounts.where(event_accounts: { status: params[:status] }) if params[:status].present?
    event_accounts.paginate_by_max_id(limit_param(DEFAULT_ACCOUNTS_LIMIT), params[:max_id], params[:since_id])
  end
end
