# frozen_string_literal: true

class Api::V1::Discovers::WatchController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:statuses' }, only: [:show]
  before_action :require_user!, only: [:show]

  def show
    @statuses = Status.where(post_type: :watch, visibility: :public).reorder(created_at: :desc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id]
    )

    render json: @statuses,
           each_serializer: REST::StatusSerializer,
           status_relationships: StatusRelationshipsPresenter.new(@statuses.pluck(:id), current_user&.account_id),
           account_relationships: AccountRelationshipsPresenter.new(@statuses.pluck(:account_id) + @statuses.pluck(:share_status_account_id).compact, current_user&.account_id),
           page_relationships: PageRelationshipsPresenter.new(@statuses.pluck(:page_id) + @statuses.pluck(:share_status_page_id), current_user&.account_id)
  end
end
