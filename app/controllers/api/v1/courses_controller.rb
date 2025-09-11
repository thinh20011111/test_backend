# frozen_string_literal: true

class Api::V1::CoursesController < Api::BaseController
  MIN_START_TIME_OFFSET = 5.minutes.freeze
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :set_course, only: [:show, :send_approval, :verify_respond, :payment_course, :list_participants, :update, :destroy]

  def index
    @course = load_course
    render json: @course, each_serializer: REST::Course::ListCourseSerializer,
           course_relationships: CourseRelationshipsPresenter.new(@course.pluck(:id), current_account.id)
  end

  def show
    render json: @course, serializer: REST::Course::CourseSerializer,
           course_relationships: CourseRelationshipsPresenter.new([@course[:id]], current_account.id),
           page_relationships: PageRelationshipsPresenter.new([@course[:page_owner_id]], current_account.id)
  end

  def create
    validate_course_host_added?
    @banner             = set_banner
    @introduction_video = set_introduction_video
    @course = Course.create!(course_params.merge(account_id: current_account.id, status: :draft, banner: @banner, introduction_video: @introduction_video))

    if params[:page_owner_id].nil?
      CourseFollower.create!(course_id: @course.id, account_id: @current_account.id)
    end

    CourseHost.create!(course: @course, account: @current_account, page_owner_id: params[:page_owner_id])

    params[:course_host_added]&.each do |target_account_id|
      @invitation_host = CourseInvitationHost.where(course: @course, account: current_account, status: :pending, target_account_id: target_account_id).first_or_initialize
      unless @invitation_host.persisted?
        @invitation_host.save
        NotifyService.new.call(@invitation_host.target_account, :course_invitation_host, @invitation_host)
      end
    end
    render json: @course, serializer: REST::Course::CourseSerializer
  end

  def send_approval
    authorize @course, :update?
    if @course.status == 'draft' || @course.status == 'rejected'
      chapter = CourseChapter.where(course_id: @course.id).pluck(:id)
      if chapter.size >= 1
        lesson = CourseLesson.where(course_chapter_id: chapter).pluck(:id)
        if lesson.size >= 1
          @course.update(status: 'pending')
          moderators = User.where(moderator: true).pluck(:account_id)
          if moderators.present?
            tmp = Course.count % moderators.count
            @course.update(moderator_id: moderators[tmp])
          end
          render_empty_success
        else
          raise Mastodon::ValidationError, 'Chưa đủ điều kiện phê duyệt khóa học, chưa đủ số bài học'
        end
      else
        raise Mastodon::ValidationError, 'Chưa đủ điều kiện phê duyệt khóa học, chưa đủ số chương'
      end
    elsif @course.status == 'pending'
      raise Mastodon::ValidationError, 'Khóa học đang trong quá trình phê duyệt'
    elsif @course.status == 'approved'
      raise Mastodon::ValidationError, 'Khóa học đã được phê duyệt'
    end
  end

  def payment_course
    if current_account.id == @course.account_id
      raise Mastodon::ValidationError, 'Không thể chuyển tiền'
    end

    account_balance = AccountBalance.where(account_id: current_account.id).first_or_create!
    target_account = Account.find(@course.account_id)
    target_account_balance = AccountBalance.where(account_id: target_account.id).first_or_create!

    account_balance.with_lock do
      paid = CourseParticipant.where(account_id: current_account.id, course_id: @course.id, price: @course.price)
      if paid.present?
        raise Mastodon::ValidationError, 'Bạn đã tham gia khóa học này'
      end

      if account_balance.balance < @course.price
        raise Mastodon::ValidationError, 'Không đủ tiền'
      end
      account_balance.balance -= @course.price
      account_balance.save!

      target_account_balance.with_lock do
        target_account_balance.balance += @course.price
        target_account_balance.save!
      end

      token = "course-#{current_account.id}-#{@course.id}"
      @transaction = Transaction.create!(transaction_params.merge(account: current_account,
                                                                  target_account_id: target_account.id,
                                                                  amount: @course.price,
                                                                  entity_id: @course.id,
                                                                  entity_type: @course.class.name,
                                                                  token: token,
                                                                  status: :success,
                                                                  transaction_type: 'expense'))
    end
    render json: @transaction, serializer: REST::TransactionSerializer, account_balance: account_balance
  end

  def list_participants
    authorize @course, :update?
    ApplicationRecord.transaction do
      @list_participants = CourseParticipant.where(course_id: @course.id)
      @list_participants.reorder(id: :desc).paginate_by_max_id(
        limit_param(DEFAULT_STATUSES_LIMIT),
        params[:max_id],
        params[:since_id]
      )
      render json: @list_participants, adapter: :json, each_serializer: REST::Course::ParticipantSerializer, root: 'data', meta: { total: @list_participants.count }
    end
  end

  def update
    authorize @course, :update?
    if @course.status == 'pending' || @course.status == 'approved'
      raise Mastodon::ValidationError, 'Không thể chỉnh sửa khóa học'
    end

    validate_course_host_added?

    update_params = course_params
    if params[:banner].present? && params[:banner][:id] != @course.banner_id.to_s
      @banner = set_banner
      update_params = update_params.merge(banner: @banner)
    end

    if params[:introduction_video].present?
      @introduction_video = set_introduction_video
      update_params = update_params.merge(introduction_video: @introduction_video)
    end

    @course.update!(update_params)
    params[:course_host_added]&.each do |target_account_id|
      @invitation = CourseInvitationHost.where(course: @course, account: current_account, status: :pending, target_account_id: target_account_id).first_or_initialize
      unless @invitation.persisted?
        @invitation.save
      end
    end

    params[:course_host_removed]&.each do |target_account_id|
      CourseInvitationHost.where(course: @course, account: current_account, target_account_id: target_account_id).destroy_all
      CourseHost.where(course: @course, account_id: target_account_id).destroy_all
    end

    render json: @course, serializer: REST::Course::CourseSerializer
  end

  def destroy
    authorize @course, :update?
    if @course.status == 'approved' || CourseParticipant.where(course_id: params[:id]).exists?
      raise Mastodon::ValidationError, 'Không thể xóa do khóa học này đã được phê duyệt'
    else
      Status.where(shared_course_id: @course.id).update(shared_course_id: nil, source_deleted: true)
      @course.destroy!
      DeleteCourseWorker.perform_async(@course.id)
      render_empty_success
    end
  end

  private

  def course_params
    params.permit(:title, :course_category_id, :price, :free, :target_audience, :description_course, :description_company,
                  :benefits, :visibility, :address, :refund_policy, :phone_number, :allow_discussion,
                  :age_restrictions, :page_owner_id, location: [:lat, :lng])
  end

  def transaction_params
    params.permit(:note, :detail_type)
  end

  def set_course
    @course = Course.find_by!(id: params[:id])
  end

  def load_course
    cached_courses
  end

  def cached_courses
    @course = Course.includes(:course_followers).where(visibility: :public)
                      .or(Course.where(visibility: :private, course_followers: { account_id: current_account.id }))
                      .or(Course.where(visibility: :friend, course_followers: { account_id: current_account.friendships.pluck(:account_id) }))
    @course = @course.merge(Course.search_by_title(params[:q])) if params[:q]
    @course = @course.merge(Course.where(course_category_id: params[:course_category_id])) if params[:course_category_id]
    @course = @course.merge(Course.where('price >= ?', params[:price_min])) if params[:price_min]
    @course = @course.merge(Course.where('price <= ?', params[:price_max])) if params[:price_max]
    @course = @course.merge(Course.where(free: params[:free])) if params[:free].present?
    @course = @course.merge(Course.where(status: params[:status])) if params[:status].present?
    @course = @course.merge(Course.where(account_id: current_account.id)) if truthy_param?(:only_current_user)
    @course = @course.merge(Course.where.not(account_id: current_account.id)) if truthy_param?(:exclude_current_user)
    @course = @course.merge(Course.where(account_id: params[:account_id])) if params[:account_id]
    @course = @course.merge(Course.where(page_owner_id: params[:page_owner_id])) if params[:page_owner_id]
    @course = @course.merge(Course.includes(:course_followers).where(course_followers: { account_id: current_account.id })) if truthy_param?(:following)
    @course = @course.merge(Course.where.not(id: CourseFollower.where(account_id: current_account.id).select(:course_id))) if truthy_param?(:unfollow)
    @course = @course.merge(Course.where.not(id: CourseParticipant.where(account_id: current_account.id).select(:course_id))) if truthy_param?(:exclude_paticipant)

    cache_collection_paginated_by_id(
      @course,
      Course,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id)
    )
  end

  def set_banner
    if params[:banner]
      media = MediaAttachment.find_by!(account: current_account, id: params[:banner][:id])
      banner_url = full_asset_url(media.file.url(:original))
      media.update!(show_url: banner_url)
      media
    end
  end

  def set_introduction_video
    if params[:introduction_video]
      media = MediaAttachment.find_by!(account: current_account, id: params[:introduction_video][:id])
      if media.file.meta['original']['duration'] > 180
        media.destroy!
        raise Mastodon::ValidationError, 'Thời lượng video tối đa là 3 phút'
      end
      introduction_video_url = full_asset_url(media.file.url(:original))
      media.update!(show_url: introduction_video_url)
      media
    end
  end

  def validate_course_host_added?
    if params[:course_host_added].present?
      target_account_ids = params[:course_host_added]
      inactive_accounts = Account.where(id: target_account_ids, locked: true).pluck(:id)
      if inactive_accounts.present?
        raise Mastodon::ValidationError, 'Một số tài khoản đã khóa'
      end
    end
  end
end
