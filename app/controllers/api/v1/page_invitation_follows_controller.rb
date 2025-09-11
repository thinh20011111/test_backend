# frozen_string_literal: true

class Api::V1::PageInvitationFollowsController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:accounts' }

  def show
    query = current_account.page_invitation_follows.where(status: :pending)
                           .where.not(page_id: current_account.excluded_from_timeline_page_ids)
    @invitations = query.paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :page_id
    )
    render json: @invitations, adapter: :json, each_serializer: REST::Page::PageInvitationFollowSerializer, root: 'data', meta: {total: query.count}
  end
end
