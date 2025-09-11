# frozen_string_literal: true

class Api::V1::FramesController < Api::BaseController
  before_action -> { doorkeeper_authorize! :follow, :'read:blocks' }
  before_action :require_user!
  def show
    render json: load_frames, each_serializer: REST::FrameSerializer
  end

  private

  def load_frames
    scope = Frame.reorder(id: :desc)
    scope = scope.search_by_keyword(params[:keyword]) if params[:keyword]
    scope.paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :id
    )
  end
end
