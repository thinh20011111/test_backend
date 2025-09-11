# frozen_string_literal: true

class Api::Admin::ReportViolationsController < Api::BaseController
  include Authorization
  before_action :set_report, only: [:show, :update, :destroy]
  before_action :require_user!
  before_action :check_staff!

  def index
    @reports = load_report.page(params[:page]).per(limit_param(20))
    @reports = cache_collection(@reports, ReportViolation)
    render json: @reports, adapter: :json, each_serializer: REST::ReportViolationSerializer,
           root: 'data', meta: { total: load_report.count }
  end

  def approved_report_violation
    if params[:entity_type].to_s == 'Status'

      @status = Status.find_by!(id: params[:entity_id])

      if @status.post_type == 'moment'
        @status.account.account_stat&.decrement!(:moments_count)
      end
      @status.update!(post_category_id: Status::CATEGORY_DOC_HAI)
      LocalNotificationProducer.call({ receiver_account_id: @status.account_id, activity_id: @status.id, activity_class_name: @status.class.name, type: :bad_status })
      # RemovalWorker.perform_async(@status.id)
    end

    if params[:entity_type].to_s == 'Page'
      @page = Page.find_by!(id: params[:entity_id])
      if @page.page_purpose == 'sell_products'
        @page.update(status: 'wait_close')
        LockPageWorker.perform_in(7.days, @page.id, 'closed')
      else
        @page.update(status: 'closed')
      end
      RemoveGorseStatusProducer.call({ entity_id: @page.id.to_s, entity_type: Page })
      UserRedisSearch.remove_status_by_entity(@page)
      if @page.job_worker_id.present?
        Sidekiq::ScheduledSet.new.find_job(@page.job_worker_id).try(:delete)
        @page.update(job_worker_id: nil)
      end
      LocalNotificationProducer.call({ receiver_account_id: @page.account_id, activity_id: @page.id, activity_class_name: @page.class.name, type: :approved_report_violation })
    end
    if params[:entity_type].to_s == 'Account'
      account = Account.find_by!(id: params[:entity_id])
      account.update(suspended_at: Time.now.utc)
      UserRedisSearch.remove_status_by_entity(account)
      RemoveGorseStatusProducer.call({ entity_id: params[:entity_type].to_s, entity_type: Account })
      SearchHistory.where(entity_type: 'Account', entity_id: account.id).delete_all
    end

    if params[:entity_type].to_s == 'Comment'
      @comment = Comment.find_by!(id: params[:entity_id])
      DestroyCommentService.new.call(@comment)
      RemovalCommentWorker.perform_async(@comment.id)
    end

    if %w(Project Group Recruit Music Event).include?(params[:entity_type])

      entity_class = params[:entity_type].constantize
      @entity = entity_class.find_by!(id: params[:entity_id])
      @entity.update(status: 'locked', updated_at: Time.zone.now)
      if params[:entity_type] == 'Group'
        SearchHistory.where(entity_type: 'Group', entity_id: @entity.id).delete_all
      end

      if params[:entity_type] == 'Group'
        Account.where(id: @entity.group_accounts.where(role: [:admin, :moderator]).select(:account_id)).select(:id).reorder(nil).find_in_batches do |followers|
          followers.each do |follower|
            LocalNotificationProducer.call({ receiver_account_id: follower.id, activity_id: @entity.id, activity_class_name: @entity.class.name, type: :approved_report_violation })
          end
        end
      else
        # LocalNotificationWorker.perform_async(@entity.account_id, @report.id, @report.class.name, :approved_report_violation)
        LocalNotificationProducer.call({ receiver_account_id: @entity.account_id, activity_id: @entity.id, activity_class_name: @entity.class.name, type: :approved_report_violation })
      end
    end

    render_empty_success
  end

  def rejected_multi_report
    unless params[:report_violation_status] == 'rejected'
      raise Mastodon::ValidationError, 'Hành động chỉ dành cho từ chối'
    end

    reports = ReportViolation.where(id: params[:entity_ids])
    if reports.where(report_violation_status: [1, 2]).exists?
      raise Mastodon::ValidationError, 'Có báo cáo đã được xử lý'
    end

    reports.update(report_violation_status: params[:report_violation_status], account_approve_id: current_account.id)
    render json: reports, adapter: :json, each_serializer: REST::ReportViolationSerializer
  end

  def show
    render json: @report, serializer: REST::ReportViolationSerializer
  end

  def destroy
    @report.destroy!
    render_empty_success
  end

  private

  def set_report
    @report = ReportViolation.find_by!(id: params[:id])
  end

  def load_report
    @report = ReportViolation.order(id: :desc)
    @report = @report.reorder(created_at: :desc) if params[:sort_by] == 'lastest'
    @report = @report.reorder(created_at: :asc) if params[:sort_by] == 'oldest'
    @report = @report.merge(ReportViolation.where(entity_type: params[:entity_type])) unless params[:entity_type].nil?
    @report = @report.merge(ReportViolation.where(account_approve_id: params[:account_approve_id])) if params[:account_approve_id]

    @report = @report.merge(ReportViolation.where(id: params[:id])) unless params[:id].nil?
    @report = @report.merge(ReportViolation.where(report_violation_status: params[:report_violation_status])) unless params[:report_violation_status].nil?
    @report = @report.merge(ReportViolation.search_by_title(params[:name])) if params[:name].present?

    @report = @report.joins(:page).where(pages: { id: params[:page_id] }) unless params[:page_id].nil?
    @report = @report.joins(:account).where(accounts: { id: params[:reporter_id] }) unless params[:reporter_id].nil?
    @report = @report.joins(:group).where(groups: { id: params[:group_id] }) unless params[:group_id].nil?
    @report = @report.joins(:recruit).where(recruits: { id: params[:recruit_id] }) unless params[:recruit_id].nil?
    @report = @report.joins(:project).where(projects: { id: params[:project_id] }) unless params[:project_id].nil?
    @report = @report.joins(:event).where(events: { id: params[:event_id] }) unless params[:event_id].nil?

    @report = @report.joins(:report_category).where(report_categories: { id: params[:report_category_id] }) unless params[:report_category_id].nil?
    @report = @report.joins(:page).where(pages: { page_purpose: params[:page_purpose] }) unless params[:page_purpose].nil?
    @report = @report.joins(:target_account).where(accounts: { id: params[:target_account_id] }) unless params[:target_account_id].nil?
    @report
  end
end
