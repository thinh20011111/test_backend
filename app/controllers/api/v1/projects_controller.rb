# frozen_string_literal: true

class Api::V1::ProjectsController < Api::BaseController
  MIN_START_TIME_OFFSET = 5.minutes.freeze
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :set_project, only: [:show, :verify_respond, :transaction, :list_backer, :update, :destroy]

  def index
    @project = load_project
    render json: @project, each_serializer: REST::ListProjectSerializer,
           project_relationships: ProjectRelationshipsPresenter.new(@project.pluck(:id), current_account.id),
           page_relationships: PageRelationshipsPresenter.new(@project.pluck(:page_owner_id).compact, current_account.id),
           account_relationships: AccountRelationshipsPresenter.new(@project.pluck(:account_id), current_account.id)
  end

  def top_projects
    @project = Project.where(status: :approved, visibility: :public, due_date: Time.zone.now..DateTime::Infinity.new)
                      .where.not(id: Project.includes(:project_follower, :project_hosts)
                                            .where(project_follower: { account_id: current_account.id })
                                            .or(Project.where(project_hosts: { account_id: current_account.id }))
                                            .pluck(:id))
                      .merge(Project.where(page_owner_id: nil).or(Project.where.not(page_owner_id: current_account.excluded_from_timeline_page_ids)))
                      .order(backers_count: :desc).limit(20)
    @project = cache_collection_paginated_by_id(@project,
                                                Project,
                                                limit_param(DEFAULT_STATUSES_LIMIT),
                                                params_slice(:max_id, :since_id, :min_id, :offset))
    render json: @project, each_serializer: REST::ListProjectSerializer,
           project_relationships: ProjectRelationshipsPresenter.new(@project.pluck(:id), current_account.id)
  end

  def show
    authorize @project, :show?
    render json: @project, serializer: REST::Project::ProjectSerializer,
           project_relationships: ProjectRelationshipsPresenter.new([@project[:id]], current_account.id),
           page_relationships: PageRelationshipsPresenter.new([@project[:page_owner_id]], current_account.id)
  end

  def create
    if project_in_the_past?
      raise Mastodon::ValidationError, 'Thời gian bắt đầu phải lớn hơn thời gian hiện tại 5 phút.'
    end

    unless current_account.identity_verification?
      raise Mastodon::ValidationError, 'Tài khoản chưa xác thực danh tính'
    end

    validate_project_host_added?

    @introduction_video           = set_introduction_video
    # @identity_card_front          = set_identity_card_front
    # @identity_card_back           = set_identity_card_back
    # @identity_verification_video  = set_identity_verification_video

    @business_license             = set_business_license
    @commitment_form              = set_commitment_form

    @project = Project.create!(project_params.merge(account_id: current_account.id,
                                                    status: :pending,
                                                    introduction_video: @introduction_video,
                                                    # identity_card_front: @identity_card_front,
                                                    # identity_card_back: @identity_card_back,
                                                    business_license: @business_license,
                                                    # identity_verification_video: @identity_verification_video,
                                                    commitment_form: @commitment_form,
                                                    approval_time: Time.zone.now))

    moderators = User.where(moderator: true).pluck(:account_id)
    if moderators.present?
      tmp = Project.count % moderators.count
      @project.update!(moderator_id: moderators[tmp])
    end

    if params[:banner].present?
      @status_media = set_media
      @status_media.update(project: @project)
      @project.update!(banner_status: @status_media)
    end

    if params[:pitchdeck].present?
      @pitchdeck = set_pitchdeck
      @project.update!(pitchdeck: @pitchdeck)
    end

    if params[:start_date].present? && params[:due_date].present?
      start_date = Time.zone.parse(params[:start_date])
      due_date = Time.zone.parse(params[:due_date])

      if start_date >= due_date
        raise Mastodon::ValidationError, 'Ngày bắt đầu phải nhỏ hơn ngày kết thúc ít nhất một ngày.'
      end
    end

    if params[:page_owner_id].nil?
      ProjectFollower.create!(project_id: @project.id, account_id: @current_account.id)
    end

    ProjectHost.create!(project: @project, account: @current_account, page_owner_id: params[:page_owner_id])

    params[:project_host_added]&.each do |target_account_id|
      @invitation = ProjectInvitationHost.where(project: @project, account: current_account, status: :pending, target_account_id: target_account_id).first_or_initialize
      unless @invitation.persisted?
        @invitation.save
        NotifyService.new.call(@invitation.target_account, :project_invitation_host, @invitation)
      end
    end

    render json: @project, serializer: REST::Project::ProjectSerializer
  end

  def transaction
    if current_account.id == @project.account_id || @project.status != 'approved'
      raise Mastodon::ValidationError, 'Không thể chuyển tiền'
    end

    if Time.now.utc > @project.due_date
      raise Mastodon::ValidationError, 'Dự án đã kết thúc'
    end

    if params[:ecoin_amount].nil? || params[:ecoin_amount].to_i <= 0
      raise Mastodon::ValidationError, 'Lượng E-Coin phải lớn hơn 0'
    end
    account_balance = AccountBalance.where(account_id: current_account.id).first_or_create!
    target_account = Account.find(@project.account_id)
    target_account_balance = AccountBalance.where(account_id: target_account.id).first_or_create!

    account_balance.with_lock do
      if account_balance.balance < params[:ecoin_amount].to_i
        raise Mastodon::ValidationError, 'Không đủ tiền'
      end
      account_balance.balance -= params[:ecoin_amount].to_i
      account_balance.save!

      target_account_balance.with_lock do
        target_account_balance.balance += params[:ecoin_amount].to_i
        target_account_balance.save!
      end
      @transaction = Transaction.create!(transaction_params.merge(account: current_account,
                                                                  target_account_id: target_account.id,
                                                                  entity_id: @project.id,
                                                                  entity_type: @project.class.name,
                                                                  source_transaction: :donate_project,
                                                                  status: :success,
                                                                  transaction_type: 'expense'))
    end
    # LocalNotificationWorker.perform_async(@project.account_id, @transaction.id, @transaction.class.name, :project_donate)
    LocalNotificationProducer.call({ receiver_account_id: @project.account_id, activity_id: @transaction.id, activity_class_name: @transaction.class.name, type: :project_donate })
    render json: @transaction, serializer: REST::TransactionSerializer, account_balance: account_balance
  end

  def list_backer
    # authorize @project, :update?
    ApplicationRecord.transaction do
      @backers = Backer.where(project_id: @project.id)
      @backers = @backers.merge(Backer.where(detail_type: params[:detail_type])) if params[:detail_type]
      @backers.reorder(id: :desc).paginate_by_max_id(
        limit_param(DEFAULT_STATUSES_LIMIT),
        params[:max_id],
        params[:since_id]
      )
      render json: @backers, adapter: :json, each_serializer: REST::BackerSerializer, root: 'data', meta: { total: @backers.count }
    end
  end

  def update
    authorize @project, :update?
    if @project.status == 'approved'
      raise Mastodon::ValidationError, 'Không thể cập nhật dự án đã phê duyệt'
    end

    validate_project_host_added?

    update_params = project_params
    if params[:banner].present?
      @status_media = set_media
      update_params = update_params.merge(banner_status: @status_media)
    end

    if params[:introduction_video].present?
      @introduction_video = set_introduction_video
      update_params = update_params.merge(introduction_video: @introduction_video)
    end

    if params[:pitchdeck].present?
      @pitchdeck = set_pitchdeck
      update_params = update_params.merge(pitchdeck: @pitchdeck)
    end

    if params[:identity_card_front].present?
      @identity_card_front = set_identity_card_front
      update_params = update_params.merge(identity_card_front: @identity_card_front)
    end

    if params[:identity_card_back].present?
      @identity_card_back = set_identity_card_back
      update_params = update_params.merge(identity_card_back: @identity_card_back)
    end

    if params[:business_license].present?
      @business_license = set_business_license
      update_params = update_params.merge(business_license: @business_license)
    end

    if params[:identity_verification_video].present?
      @identity_verification_video = set_identity_verification_video
      update_params = update_params.merge(identity_verification_video: @identity_verification_video)
    end

    if params[:commitment_form].present?
      @commitment_form = set_commitment_form
      update_params = update_params.merge(commitment_form: @commitment_form)
    end

    if @project.status == 'rejected'
      @project.update!(update_params.merge(status: 'pending', approval_time: Time.zone.now))
    elsif @project.status == 'pending'
      @project.update!(update_params.merge(approval_time: Time.zone.now))
    end
    params[:project_host_added]&.each do |target_account_id|
      @invitation = ProjectInvitationHost.where(project: @project, account: current_account, status: :pending, target_account_id: target_account_id).first_or_initialize
      unless @invitation.persisted?
        @invitation.save
        NotifyService.new.call(@invitation.target_account, :project_invitation_host, @invitation)
      end
    end

    params[:project_host_removed]&.each do |target_account_id|
      ProjectInvitationHost.where(project: @project, account: current_account, target_account_id: target_account_id).destroy_all
      ProjectHost.where(project: @project, account_id: target_account_id).destroy_all
    end

    render json: @project, serializer: REST::Project::ProjectSerializer
  end

  def share
    @project = Project.find_by!(id: params[:project_id])
    if share_params[:group_id]
      ProjectGroup.where(project_id: @project[:id], group_id: share_params[:group_id]).first_or_create!
    elsif share_params[:page_id]
      ProjectPage.where(project_id: @project[:id], page_id: share_params[:page_id]).first_or_create!
    end

    @status = PostStatusService.new.call(current_user.account, share_params.merge(text: share_params['status'], page_id: share_params[:page_id], group_id: share_params[:group_id], post_type: 'project_shared',
                                                                                  shared_project_id: @project[:id]))
    render json: @status, serializer: REST::StatusSerializer
  end

  def destroy
    authorize @project, :update?
    if @project.status == 'approved'
      raise Mastodon::ValidationError, 'Không thể xóa dự án đã phê duyệt'
    else
      Status.where(shared_project_id: @project.id).update(shared_project_id: nil, source_deleted: true)

      @project.project_hosts.each do |project_host|
        if project_host.account_id != current_account.id && project_host.account_id != @project.account_id
          NotifyService.new.call(project_host.account, :destroy_project, @project, current_account.id)
        end
      end
      @project.destroy!
      DeleteProjectWorker.perform_async(@project.id)
      render_empty_success
    end
  end

  def advertised_projects
    @advertised_projects = Project.where('due_date < ?', Time.now).order('created_at DESC').limit(2)
    render json: @advertised_projects
  end

  private

  def project_params
    params.permit(:title, :description_project, :description_company, :phone_number, :plan, :category_id, :target_value, :start_date, :due_date,
                  :page_owner_id, :address, :risks, :refund_policy, :visibility, location: [:lat, :lng])
  end

  def transaction_params
    params.permit(:note, :ecoin_amount)
  end

  def share_params
    params.permit(:group_id, :page_id, :status,
                  :spoiler_text,
                  :visibility)
  end

  def set_project
    @project = Project.find_by!(id: params[:id])
  end

  def load_project
    cached_projects
  end

  def cached_projects
    @project = Project.where(visibility: :public)
    # .or(Project.where(visibility: :private, project_follower: { account_id: current_account.id }))
    # .or(Project.where(visibility: :friend, project_follower: { account_id: current_account.friendships.pluck(:account_id) }))
    @project = @project.merge(Project.where.not(account_id: Account.list_blocks(current_account)))
    @project = @project.where(Account.where('projects.account_id = accounts.id').without_suspended.select(1).arel.exists)
    if !truthy_param?(:joined_projects)
      block_page_scope = Project.where(page_owner_id: nil).or(Project.where.not(page_owner_id: current_account.excluded_from_timeline_page_ids))
      @project = @project.merge(block_page_scope)
    else
      @project = @project.merge(Project.includes(:backers).where(backers: { account_id: current_account.id }))
    end
    @project = @project.merge(Project.where(status: params[:status])) if params[:status]
    @project = @project.merge(Project.search_by_title(params[:keyword])) if params[:keyword]
    @project = @project.merge(Project.where(category_id: params[:category_id])) if params[:category_id]
    @project = @project.merge(Project.includes(:project_hosts).where(project_hosts: { account_id: current_account.id }).or(Project.where(page_owner_id: PageAccount.where(account_id: current_account.id).select(:page_id)))) if truthy_param?(:only_current_user)
    if truthy_param?(:exclude_current_user)
      @project = @project.where.not(account_id: current_account.id)
                         .where.not(id: Project.includes(:project_follower, :project_hosts)
                                                .where(project_follower: { account_id: current_account.id })
                                                .or(Project.where(project_hosts: { account_id: current_account.id }))
                                                .pluck(:id))
    end
    @project = @project.merge(Project.includes(:project_follower).where(project_follower: { account_id: current_account.id })) if truthy_param?(:following)
    @project = @project.merge(Project.where.not(id: params[:exclude_project_id])) if params[:exclude_project_id]
    @project = @project.merge(Project.where(status: 'approved').order(Arel.sql('RANDOM()'))) if truthy_param?(:suggest_project)

    if @project.where(account_id: current_account.id).exists? || @project.merge(Project.includes(:project_invitation_hosts).where(project_invitation_hosts: { target_account_id: current_account.id })).exists?
      @project = @project.merge(Project.where(status: params[:status])) if params[:status].present?
    else
      @project = @project.merge(Project.where(status: [:approved]))
    end

    if params[:time] == 'past'
      @project = @project.merge(Project.where(due_date: Time.zone.at(0)..Time.zone.now))
    elsif params[:time] == 'upcoming'
      @project = @project.merge(Project.where(start_date: Time.zone.now..DateTime::Infinity.new))
    elsif params[:time] == 'now'
      @project = @project.merge(Project.where(start_date: Time.zone.at(0)..Time.zone.now, due_date: Time.zone.now..DateTime::Infinity.new))
    end
    cache_collection_paginated_by_id(
      @project,
      Project,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id, :offset)
    )
  end

  def project_in_the_past?
    params['start_date'].present? && Time.zone.parse(params['start_date']) <= Time.zone.now + MIN_START_TIME_OFFSET
  end

  def set_media
    if params[:banner]
      @media_attachment = if params[:banner][:id]
                            MediaAttachment.find(params[:banner][:id])
                          else
                            current_account.media_attachments.create!(file: params[:banner][:file], show_url: params[:banner][:show_url])
                          end
      if @media_attachment.status_media&.post_type == 'project_banner' && @media_attachment.status_media&.project_id == @project.id
        @status_banner = @media_attachment.status_media
        @status_banner.update(updated_at: Time.now.utc)
        if params[:page_owner_id].present?
          @status_banner.update(page_id: params[:page_owner_id])
        end
      else
        if @media_attachment.status_media
          dup_media = @media_attachment.dup
          dup_media.file = @media_attachment.file
          dup_media.save
          @media_attachment = dup_media
        end
        @status_banner = create_status([@media_attachment[:id]], :project_banner, params[:banner][:title], params[:page_owner_id])
      end

      @media_attachment.update(status: @status_banner, status_media: @status_banner, description: params[:banner][:title], show_url: params[:banner][:show_url])
      @status_banner
    end
  end

  def set_introduction_video
    if params[:introduction_video]
      media = MediaAttachment.find_by!(id: params[:introduction_video][:id])
      if media.file.meta['original']['duration'] > 180
        media.destroy!
        raise Mastodon::ValidationError, 'Thời lượng video tối đa là 3 phút'
      end
      media.update!(attachment_linked: true)
      media
    end
  end

  def set_pitchdeck
    if params[:pitchdeck]
      media = MediaAttachment.find_by!(id: params[:pitchdeck][:id])
      media.update!(attachment_linked: true)
      media
    end
  end

  def set_identity_card_front
    if params[:identity_card_front]
      media = MediaAttachment.find_by!(account: current_account, id: params[:identity_card_front][:id])
      media.update!(attachment_linked: true)
      media
    end
  end

  def set_identity_card_back
    if params[:identity_card_back]
      media = MediaAttachment.find_by!(account: current_account, id: params[:identity_card_back][:id])
      media.update!(attachment_linked: true)
      media
    end
  end

  def set_business_license
    if params[:business_license]
      media = MediaAttachment.find_by!(id: params[:business_license][:id])
      media.update!(attachment_linked: true)
      media
    end
  end

  def set_identity_verification_video
    if params[:identity_verification_video]
      media = MediaAttachment.find_by!(account: current_account, id: params[:identity_verification_video][:id])
      if media.file.meta['original']['duration'] > 30
        media.destroy!
        raise Mastodon::ValidationError, 'Thời lượng video tối đa là 30 giây'
      end
      media.update!(attachment_linked: true)
      media
    end
  end

  def set_commitment_form
    if params[:commitment_form]
      media = MediaAttachment.find_by!(id: params[:commitment_form][:id])
      media.update!(attachment_linked: true)
      media
    end
  end

  def create_status(media_ids, post_type, title, page_owner_id = nil)
    PostStatusService.new.call(
      current_user.account,
      page_id: page_owner_id,
      text: title,
      media_ids: media_ids,
      visibility: params[:visibility],
      with_rate_limit: true,
      post_type: post_type,
      project_id: @project[:id]
    )
  end

  def validate_project_host_added?
    if params[:project_host_added].present?
      target_account_ids = params[:project_host_added]
      inactive_accounts = Account.where(id: target_account_ids, locked: true).pluck(:id)
      if inactive_accounts.present?
        raise Mastodon::ValidationError, 'Một số tài khoản đã khóa'
      end
    end
  end
end
