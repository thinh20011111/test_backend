# frozen_string_literal: true

class Api::V1::RecruitsController < Api::BaseController
  include Authorization
  include RoutingHelper
  include AddressConcern

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :set_recruit, only: [:show, :update, :destroy]

  def index
    @recruit = load_recruit
    render json: @recruit, each_serializer: REST::Recruit::ListRecruitSerializer,
           recruit_relationships: RecruitRelationshipsPresenter.new(@recruit.pluck(:id), current_account.id)
  end

  def show
    authorize @recruit, :show?
    render json: @recruit, serializer: REST::Recruit::RecruitSerializer,
           recruit_relationships: RecruitRelationshipsPresenter.new([@recruit[:id]], current_account.id),
           page_relationships: PageRelationshipsPresenter.new([@recruit[:page_owner_id]], current_account.id)
  end

  def create
    if params[:province_id].present? || params[:district_id].present? || params[:ward_id].present?
      check_address!
    end

    unless current_account.identity_verification?
      raise Mastodon::ValidationError, 'Tài khoản chưa xác thực danh tính'
    end

    @recruit = Recruit.create!(recruit_params.merge(account_id: current_account.id))

    if params[:banner].present?
      @status_media = set_media
      @recruit.update(banner: @status_media)
    end
    if params[:page_owner_id].nil?
      RecruitFollower.create!(recruit_id: @recruit.id, account_id: @current_account.id)
    end

    render json: @recruit, serializer: REST::Recruit::RecruitSerializer
  end

  def update
    authorize @recruit, :update?
    update_params = recruit_params
    if params[:province_id].present? || params[:district_id].present? || params[:ward_id].present?
      check_address!
    end
    if params[:banner].present?
      @status_media = set_media
      update_params = update_params.merge(banner: @status_media)
      @status_media.update(attachment_linked: true)
    end
    @recruit.update!(update_params)

    render json: @recruit, serializer: REST::Recruit::RecruitSerializer
  end

  def destroy
    authorize @recruit, :update?
    Status.where(shared_recruit_id: @recruit.id).update(shared_recruit_id: nil, source_deleted: true)
    @recruit.destroy!
    DeleteRecruitWorker.perform_async(@recruit.id)
    render_empty_success
  end

  private

  def recruit_params
    params.permit(:title, :recruit_category_id, :work_experience, :working_form, :level, :recruitments_count, :province_id, :district_id, :ward_id,
                  :gender, :salary_min, :salary_max, :job_description, :company_description, :requirement, :visibility,
                  :benefits, :due_date, :address, :page_id, :page_owner_id, location: [:lat, :lng])
  end

  def set_recruit
    @recruit = Recruit.find_by!(id: params[:id])
  end

  def load_recruit
    cached_recruit
  end

  def cached_recruit
    @recruit = Recruit.includes(:recruit_followers)
    @recruit = @recruit.merge(Recruit.where.not(account_id: Account.list_blocks(current_account)))
    @recruit = @recruit.merge(Recruit.where(status: %w(active suggestion)).or(Recruit.where(status: 'locked').where(account_id: current_account.id)))
    block_page_scope = Recruit.where(page_owner_id: nil).or(Recruit.where.not(page_owner_id: current_account.excluded_from_timeline_page_ids))
    @recruit = @recruit.merge(block_page_scope)
    unless truthy_param?(:only_current_user)
      @recruit = @recruit.where(visibility: :public)
                         .or(Recruit.where(visibility: :private, recruit_followers: { account_id: current_account.id }))
                         .or(Recruit.where(visibility: :friend, recruit_followers: { account_id: current_account.id }))
    end

    @recruit = @recruit.merge(Recruit.search_by_title(params[:q])) if params[:q]
    @recruit = @recruit.merge(Recruit.where(recruit_category_id: params[:recruit_category_id])) if params[:recruit_category_id]
    @recruit = @recruit.merge(Recruit.where(gender: params[:gender])) if params[:gender]
    @recruit = @recruit.merge(Recruit.where(working_form: params[:working_form].strip)) if params[:working_form]
    @recruit = @recruit.merge(Recruit.where(level: params[:level])) if params[:level]
    @recruit = @recruit.merge(Recruit.where(status: params[:status])) if params[:status]
    @recruit = @recruit.merge(Recruit.where('salary_max >= ?', params[:salary_min])) if params[:salary_min] && !!(params[:salary_min] =~ /\A\d+(\.\d+)?\z/)
    @recruit = @recruit.merge(Recruit.where('salary_min <= ?', params[:salary_max])) if params[:salary_max] && !!(params[:salary_max] =~ /\A\d+(\.\d+)?\z/)
    @recruit = @recruit.merge(Recruit.where(account_id: current_account.id).or(Recruit.where(page_owner_id: PageAccount.where(account_id: current_account.id, role: [:admin, :moderator, :owner]).pluck(:page_id)))) if truthy_param?(:only_current_user)
    if truthy_param?(:exclude_current_user)
      @recruit = @recruit.where.not(account_id: current_account.id)
                         .where.not(id: Recruit.includes(:recruit_followers, :recruit_applies)
                                              .where(recruit_followers: { account_id: current_account.id })
                                              .or(Recruit.where(recruit_applies: { account_id: current_account.id }))
                                              .pluck(:id))
    end
    @recruit = @recruit.merge(Recruit.where(account_id: params[:account_id])) if params[:account_id]
    @recruit = @recruit.merge(Recruit.where(page_owner_id: params[:page_owner_id])) if params[:page_owner_id]
    @recruit = @recruit.merge(Recruit.includes(:recruit_followers).where(recruit_followers: { account_id: current_account.id }).reorder('recruit_followers.updated_at DESC')) if truthy_param?(:following)
    @recruit = @recruit.merge(Recruit.where(work_experience: params[:work_experience].strip)) if params[:work_experience]
    @recruit = @recruit.merge(Recruit.where(province_id: params[:province_id])) if params[:province_id]
    @recruit = @recruit.merge(Recruit.where(district_id: params[:district_id])) if params[:district_id]
    @recruit = @recruit.merge(Recruit.where(ward_id: params[:ward_id])) if params[:ward_id]
    @recruit = @recruit.merge(Recruit.where.not(id: params[:exclude_recruit_id])) if params[:exclude_recruit_id]

    if params[:time] == 'past'
      @recruit = @recruit.merge(Recruit.where(due_date: Time.zone.at(0)..Time.zone.now))
    elsif params[:time] == 'now'
      @recruit = @recruit.merge(Recruit.where(due_date: Time.zone.now..DateTime::Infinity.new))
    end

    if params[:recruit_category_id].present? && params[:recruit_id].present?
      @recruit = @recruit.merge(Recruit.where(recruit_category_id: params[:recruit_category_id]).where.not(id: params[:recruit_id]))
    end

    cache_collection_paginated_by_id(
      @recruit,
      Recruit,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id, :offset)
    )
  end

  def set_media
    if params[:banner]
      @media_attachment = if params[:banner][:id]
                            MediaAttachment.find(params[:banner][:id])
                          else
                            current_account.media_attachments.create!(file: params[:banner][:file], show_url: params[:banner][:show_url])
                          end
      @media_attachment
    end
  end
end
