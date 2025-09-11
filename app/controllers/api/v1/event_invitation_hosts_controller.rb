# frozen_string_literal: true

class Api::V1::EventInvitationHostsController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:accounts' }

  def show
    @events = load_events.reorder(event_id: :desc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :event_id
    )

    render json: @events, adapter: :json, each_serializer: REST::Event::EventInvitationHostSerializer, root: 'data', meta: { total: load_events.count },
           event_relationships: EventRelationshipsPresenter.new(@events.pluck(:event_id), current_account.id)
  end

  private

  def load_events
    EventInvitationHost.where(target_account_id: current_account.id, status: :pending)
                       .where.not(event_id: Event.where(page_owner_id: current_account.excluded_from_timeline_page_ids).select(:id))
  end
end
