# frozen_string_literal: true

class Api::V1::EventInvitationsController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:accounts' }

  def show
    @events = load_events.reorder(event_id: :desc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :event_id
    )
    cache_events = cache_collection(@events, EventInvitation, [event: [:banner, :page_owner], account: [avatar_media: [:frame]], target_account: [avatar_media: [:frame]]])
    render json: cache_events, adapter: :json, each_serializer: REST::Event::EventInvitationSerializer, root: 'data', meta: { total: load_events.count },
           event_relationships: EventRelationshipsPresenter.new(cache_events.pluck(:event_id), current_account.id)
  end

  private

  def load_events
    EventInvitation.where(target_account_id: current_account.id, status: :pending)
                   .where.not(event_id: Event.where(page_id: current_account.excluded_from_timeline_page_ids).select(:id))
                   .where.not(account_id: current_account.excluded_from_timeline_account_ids)
  end
end
