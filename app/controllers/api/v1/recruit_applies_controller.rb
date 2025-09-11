# frozen_string_literal: true

class Api::V1::RecruitAppliesController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:accounts' }

  def show
    @recruit = load_recruits.reorder(recruit_id: :desc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :recruit_id
    )

    render json: @recruit, adapter: :json, each_serializer: REST::Recruit::RecruitApplySerializer,
           without_account: true,
           root: 'data', meta: { total: load_recruits.count },
           recruit_relationships: RecruitRelationshipsPresenter.new(@recruit.pluck(:recruit_id), current_account.id)
  end

  private

  def load_recruits
    @recruit = RecruitApply.where(account_id: current_account.id)
                           .where.not(recruit_id: Recruit.where(page_id: current_account.excluded_from_timeline_page_ids)
                                                         .or(Recruit.where(page_id: nil, account_id: current_account.excluded_from_timeline_account_ids)).select(:id))
                           .includes(recruit: [:recruit_category, :banner, :province, :district,
                                               page: [:page_categories, :avatar_media, :banner],
                                               page_owner: [:page_categories, :avatar_media, :banner]])
    @recruit = @recruit.merge(RecruitApply.where(status: params[:status])) if params[:status]
    @recruit
  end
end
