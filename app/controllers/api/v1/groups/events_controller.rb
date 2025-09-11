# frozen_string_literal: true
# Có thể file thừa

class Api::V1::Groups::EventsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :read, :'read:groups' }, only: [:show]
  before_action -> { doorkeeper_authorize! :write, :'write:groups' }, except: [:show]

  before_action :require_user!
  before_action :set_group

  def show
    authorize @group, :is_member?
    @events = load_events
    render json: @events, each_serializer: REST::Event::EventSerializer
  end

  private

  def set_group
    @group = Group.find(params[:group_id])
  end

  def load_events
    @group.events.where(visibility: [:public, :friend])
          .paginate_by_max_id(limit_param(DEFAULT_EVENT_LIMIT), params[:max_id], params[:since_id])
  end
end
