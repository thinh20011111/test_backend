# frozen_string_literal: true

class Api::V1::Events::HostsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_event

  def show
    @accounts = load_accounts
    render json: @accounts, each_serializer: REST::Event::EventHostSerializer,
           page_relationships: PageRelationshipsPresenter.new(@accounts.pluck(:page_owner_id), current_account.id)
  end

  def destroy
    EventHost.where(account: current_account, event: @event).destroy!
    render_empty_success
  end

  private

  def set_event
    @event = Event.find(params[:event_id])
  end

  def load_accounts
    event_hosts = @event.event_hosts.order(id: :desc)
    event_hosts.paginate_by_max_id(limit_param(DEFAULT_ACCOUNTS_LIMIT), params[:max_id], params[:since_id])
  end
end
