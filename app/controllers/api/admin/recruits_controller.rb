# frozen_string_literal: true

class Api::Admin::RecruitsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :check_staff!
  before_action :set_recruit, only: [:show, :update]

  def index
    @recruit = load_recruit.page(params[:page]).per(limit_param(20))
    @recruit = cache_collection(@recruit, Recruit)
    render json: @recruit, adapter: :json, each_serializer: REST::Recruit::RecruitSerializer,
           root: 'data', meta: { total: load_recruit.count }
  end

  def show
    render json: @recruit, serializer: REST::Recruit::RecruitSerializer
  end

  def update
    if params[:recruit_ids].present?
      @recruits = Recruit.where(id: params[recruit_ids])
      @recruits.update_all(status: params[:status], updated_at: Time.zone.now)
      render json: @recruits, each_serializer: REST::Recruit::RecruitSerializer
    else
      @recruit.update!(status: params[:status])
      render json: @recruit, serializer: REST::Recruit::RecruitSerializer
    end
  end

  private

  def set_recruit
    if params[:id]
      @recruit = Recruit.find_by!(id: params[:id])
    end
  end

  def load_recruit
    @recruit = if params[:sort_by] == 'newest'
                 Recruit.order(created_at: :desc)
               elsif params[:sort_by] == 'oldest'
                 Recruit.order(created_at: :asc)
               else
                 Recruit.order(id: :desc)
               end
    @recruit = @recruit.where(status: [:active, :suggestion])
    @recruit = @recruit.merge(Recruit.search_by_title(params[:q])) if params[:q]
    @recruit = @recruit.merge(Recruit.where(id: params[:recruit_id])) if params[:recruit_id]
    @recruit = @recruit.merge(Recruit.where(account_id: params[:account_id])) if params[:account_id]
    @recruit = @recruit.merge(Recruit.where(recruit_category_id: params[:recruit_category_id])) if params[:recruit_category_id]
    @recruit = @recruit.merge(Recruit.where(gender: params[:gender])) if params[:gender]
    @recruit = @recruit.merge(Recruit.where(working_form: params[:working_form])) if params[:working_form]
    @recruit = @recruit.merge(Recruit.where(level: params[:level])) if params[:level]
    @recruit = @recruit.merge(Recruit.where(status: params[:status])) if params[:status]
    @recruit = @recruit.merge(Recruit.where('salary_max >= ?', params[:salary_min])) if params[:salary_min]
    @recruit = @recruit.merge(Recruit.where('salary_min <= ?', params[:salary_max])) if params[:salary_max]
    @recruit = @recruit.merge(Recruit.where(account_id: current_account.id)) if truthy_param?(:only_current_user)
    @recruit = @recruit.merge(Recruit.where(account_id: params[:account_id])) if params[:account_id]
    @recruit = @recruit.merge(Recruit.where(page_owner_id: params[:page_owner_id])) if params[:page_owner_id]
    @recruit = @recruit.merge(Recruit.includes(:recruit_followers).where(recruit_followers: { account_id: current_account.id })) if truthy_param?(:following)
    @recruit = @recruit.merge(Recruit.where(work_experience: params[:work_experience])) if params[:work_experience]
    @recruit = @recruit.merge(Recruit.where(province_id: params[:province_id])) if params[:province_id]
    @recruit = @recruit.merge(Recruit.where(district_id: params[:district_id])) if params[:district_id]
    @recruit = @recruit.merge(Recruit.where(ward_id: params[:ward_id])) if params[:ward_id]

    if params[:time] == 'past'
      @recruit = @recruit.merge(Recruit.where(due_date: Time.zone.at(0)..Time.zone.now))
    elsif params[:time] == 'now'
      @recruit = @recruit.merge(Recruit.where(due_date: Time.zone.now..DateTime::Infinity.new))
    end

    if params[:recruit_category_id].present? && params[:recruit_id].present?
      @recruit = @recruit.merge(Recruit.where(recruit_category_id: params[:recruit_category_id]).where.not(id: params[:recruit_id]))
    end
    @recruit
  end
end
