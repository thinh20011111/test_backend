# frozen_string_literal: true

class Api::Admin::EventsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :check_staff!
  before_action :set_event, only: [:show, :update]

  def index
    @event = load_event.page(params[:page]).per(limit_param(20))
    @event = cache_collection(@event, Event)
    render json: @event, adapter: :json, each_serializer: REST::Lightweight::EventSerializer,
           root: 'data', meta: { total: load_event.count }
  end

  def show
    render json: @event, serializer: REST::Event::EventSerializer
  end

  def update
    if params[:event_ids].present?
      @events = Event.where(id: params[event_ids])
      @events.update_all(status: params[:status], updated_at: Time.zone.now)
      render json: @events, each_serializer: REST::Event::EventSerializer
    else
      @event.update!(status: params[:status])
      render json: @event, serializer: REST::Event::EventSerializer
    end
  end

  private

  def set_event
    if params[:id]
      @event = Event.find_by!(id: params[:id])
    end
  end

  def load_event
    @events = if params[:sort_by] == 'newest'
                Event.order(created_at: :desc)
              elsif params[:sort_by] == 'oldest'
                Event.order(created_at: :asc)
              else
                Event.order(id: :desc)
              end
    @events = @events.merge(Event.search_by_title(params[:keyword])) if params[:keyword]
    @events = @events.merge(Event.where(id: params[:event_id])) if params[:event_id]
    @events = @events.merge(Event.where(account_id: params[:account_id])) if params[:account_id]
    @events = @events.merge(Event.where(event_type: params[:event_type])) if params[:event_type]
    @events = @events.merge(Event.where(category_id: params[:category_id])) if params[:category_id]
    @events = @events.merge(Event.where(page_id: params[:page_id])) if params[:page_id]
    @events = @events.merge(Event.where(status: params[:status])) if params[:status]
    @events = @events.merge(Event.includes(:event_accounts).where.not(event_accounts: { account: current_account })) if truthy_param?(:exclude_current_user)
    if params[:event_account_status] == 'hosting'
      @events = @events.merge(Event.includes(:event_hosts).where(event_hosts: { account: current_account }))
    elsif params[:event_account_status]
      @events = @events.merge(Event.includes(:event_accounts).where(event_accounts: { status: params[:event_account_status], account: current_account }))
    end

    if params[:time] == 'past'
      @events = @events.joins(:event_accounts, :event_hosts)
                       .where(
                         event_accounts: { account_id: current_account.id }
                       )
                       .or(
                         @events.joins(:event_accounts, :event_hosts)
                                      .where(event_hosts: { account_id: current_account.id })
                       )
                       .merge(Event.where(start_time: Time.zone.at(0)..Time.zone.now))
    elsif params[:time] == 'upcoming'
      @events = @events.merge(Event.where(start_time: Time.zone.now..DateTime::Infinity.new))
    end
    @events
  end
end
