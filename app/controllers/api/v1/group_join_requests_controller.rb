# frozen_string_literal: true

class Api::V1::GroupJoinRequestsController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:accounts' }

  def show
    @groups = load_groups.paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :id
    )
    render json: @groups, adapter: :json, each_serializer: REST::GroupSerializer, root: 'data', meta: { total: load_groups.count }
  end

  private

  def load_groups
    Group.where(id: current_account.group_join_requests.where(status: :pending).select(:group_id)).reorder(id: :desc)
  end
end
