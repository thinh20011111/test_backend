# frozen_string_literal: true
# Có thể file thừa

class Api::V1::Pages::EventsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :read, :'read:pages' }, only: [:show]
  before_action -> { doorkeeper_authorize! :write, :'write:pages' }, except: [:show]

  before_action :require_user!
  before_action :set_page

  def show
    @events = load_events
    render json: @events, each_serializer: REST::Event::EventSerializer
  end

  private

  def set_page
    @page = Page.find(params[:page_id])
  end

  def load_events
    @page.events.where(visibility: [:public, :friend])
          .paginate_by_max_id(limit_param(DEFAULT_EVENT_LIMIT), params[:max_id], params[:since_id])
  end
end
