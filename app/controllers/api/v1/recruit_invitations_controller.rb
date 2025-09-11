# frozen_string_literal: true

class Api::V1::RecruitInvitationsController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:accounts' }

  def show
    @recruit = load_recruits

    if params[:sort_by] == 'newest'
      @recruit = @recruit.reorder(created_at: :desc)
    elsif params[:sort_by] == 'oldest'
      @recruit = @recruit.reorder(created_at: :asc)
    else
      @recruit = @recruit.reorder(recruit_id: :desc)
    end

    @recruit = @recruit.paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :recruit_id
    )
    @recruit = cache_collection(@recruit, RecruitInvitation)
    render json: @recruit, adapter: :json, each_serializer: REST::Recruit::RecruitInvitationSerializer, root: 'data', meta: { total: load_recruits.count },
           recruit_relationships: RecruitRelationshipsPresenter.new(@recruit.pluck(:recruit_id), current_account.id)
  end

  private

  def load_recruits
    RecruitInvitation.where(target_account_id: current_account.id, status: :pending)
                     .where.not(recruit_id: Recruit.where(page_id: current_account.excluded_from_timeline_page_ids).select(:id))
                     .where.not(account_id: current_account.excluded_from_timeline_account_ids)
  end
end
