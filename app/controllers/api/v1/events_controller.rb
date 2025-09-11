class Api::V1::EventsController < Api::BaseController
  MIN_START_TIME_OFFSET = 5.minutes.freeze
  PAGES_PER_PAGE = 50

  include Authorization
  before_action -> { doorkeeper_authorize! :write }

  before_action :require_user!
  before_action :set_event, except: [:index, :create, :share]

  def index
    @events = load_events
    render json: @events, each_serializer: REST::Event::ListEventSerializer,
           event_relationships: EventRelationshipsPresenter.new(@events.pluck(:id), current_account.id)
  end

  def load_events
    cached_events
  end

  def cached_events
    default_scope = Event.joins(:event_accounts).where(visibility: :public)
                         .or(Event.where(event_accounts: { account_id: current_account.id }))
                         .or(Event.where(visibility: :friend, account_id: current_account.friendships.select(:account_id))).distinct

    default_scope = default_scope.where.not(status: :locked)
    default_scope = default_scope.merge(Event.where.not(account_id: current_account.excluded_from_timeline_account_ids))
    block_page_scope = Event.where(page_id: nil).or(Event.where.not(page_id: current_account.excluded_from_timeline_page_ids))
    default_scope = default_scope.merge(block_page_scope)
    default_scope = default_scope.merge(Event.search_by_title(params[:keyword])) if params[:keyword]

    default_scope = default_scope.merge(Event.where(event_type: params[:event_type])) if params[:event_type]
    default_scope = default_scope.merge(Event.where(category_id: params[:category_id])) if params[:category_id]
    default_scope = default_scope.merge(Event.where(page_id: params[:page_id])) if params[:page_id]
    default_scope = default_scope.merge(Event.where(status: params[:status])) if params[:status]
    default_scope = default_scope.merge(Event.where.not(id: params[:exclude_event_id])) if params[:exclude_event_id]

    if params[:status] == 'suggestion'
      default_scope = default_scope.merge(Event.where(status: 'suggestion')).reorder(status: :desc)
    end
    default_scope = default_scope.merge(Event.includes(:event_accounts).where.not(event_accounts: { account: current_account })) if truthy_param?(:exclude_current_user)
    if params[:event_account_status] == 'hosting'
      default_scope = default_scope.merge(Event.includes(:event_hosts).where(event_hosts: { account: current_account }).or(Event.where(page_id: PageAccount.where(account_id: current_account.id, role: [:admin, :moderator, :owner]).pluck(:page_id))))
    elsif params[:event_account_status] == 'going'
      default_scope = default_scope.merge(Event.includes(:event_accounts).where(event_accounts: { status: params[:event_account_status], account: current_account })).where(start_time: Time.zone.now..DateTime::Infinity.new)
    elsif params[:event_account_status]
      default_scope = default_scope.merge(Event.includes(:event_accounts).where(event_accounts: { status: params[:event_account_status], account: current_account }))
    end

    if params[:time] == 'past'
      default_scope = default_scope.past_events
    elsif params[:time] == 'upcoming'
      default_scope = default_scope.merge(Event.where(start_time: Time.zone.now..DateTime::Infinity.new))
    end

    cache_collection_paginated_by_id(
      default_scope,
      Event,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id, :offset)
    )
  end

  def show
    authorize @event, :show?
    render json: @event, serializer: REST::Event::EventSerializer,
           event_relationships: EventRelationshipsPresenter.new([@event[:id]], current_account.id),
           page_relationships: PageRelationshipsPresenter.new([@event.page_id, @event.page_owner_id].compact, current_account.id)
  end

  def create
    if event_in_the_past?
      raise Mastodon::ValidationError, 'Start time must be greater than current time 5 minutes.'
    end

    validate_event_host_added?

    @event = Event.create!(event_params.merge(account: current_account, event_type: params[:event_type], page_id: params[:page_owner_id]))

    if params[:banner].present?
      @status_media = set_media
    end
    if @status_media
      @status_media.update(event: @event)
      @event.update(banner_status: @status_media)
    end
    if params[:page_owner_id].nil?
      EventAccount.create(event: @event, account: @current_account, status: 'going')
    elsif params[:page_owner_id].present? && params[:visibility] != 'public'
      raise Mastodon::ValidationError, 'Page chỉ có thể tạo sự kiện công khai. '
    end
    if params[:start_time].present? && params[:end_time].present?
      start_time = Time.zone.parse(params[:start_time])
      end_time = Time.zone.parse(params[:end_time])

      if start_time >= end_time
        raise Mastodon::ValidationError, 'Thời gian bắt đầu sự kiện phải nhỏ hơn thời gian kết thúc sự kiện.'
      end
    end

    EventHost.create!(event: @event, account: @current_account, page_owner_id: params[:page_owner_id])

    params[:event_host_added]&.each do |target_account_id|
      @invitation = EventInvitationHost.where(event: @event, account: current_account, status: :pending, target_account_id: target_account_id).first_or_initialize
      unless @invitation.persisted?
        @invitation.save
        NotifyService.new.call(@invitation.target_account, :event_invitation_host, @invitation)
      end
    end
    # if event_params[:page_id] || event_params[:group_id]
    #   @status = PostStatusService.new.call(current_user.account, page_id: event_params[:page_id],
    #     group_id: event_params[:group_id],
    #     share_event_id: @event[:id], post_type: 'event_shared')
    # end
    render json: @event, serializer: REST::Event::EventSerializer
  end

  def update
    authorize @event, :update?
    update_params = event_params
    validate_event_host_added?

    if params[:banner].present?
      @status_media = set_media
      update_params = update_params.merge(banner_status: @status_media)
    end

    @event.update!(update_params)
    params[:event_host_added]&.each do |target_account_id|
      @invitation = EventInvitationHost.where(event: @event, account: current_account, status: :pending, target_account_id: target_account_id).first_or_initialize
      unless @invitation.persisted?
        @invitation.save
        NotifyService.new.call(@invitation.target_account, :event_invitation_host, @invitation)
      end
    end

    params[:event_host_removed]&.each do |target_account_id|
      EventInvitationHost.where(event: @event, account: current_account, target_account_id: target_account_id).destroy_all
      EventHost.where(event: @event, account_id: target_account_id).destroy_all
    end

    render json: @event, serializer: REST::Event::EventSerializer
  end

  def share
    @event = Event.find_by!(id: params[:event_id])
    authorize @event, :update?
    if share_params[:group_id]
      EventGroup.where(event_id: @event[:id], group_id: share_params[:group_id]).first_or_create!
    elsif share_params[:page_id]
      EventPage.where(event_id: @event[:id], page_id: share_params[:page_id]).first_or_create!
    end

    @status = PostStatusService.new.call(current_user.account, share_params.merge(text: share_params['status'], page_id: share_params[:page_id], group_id: share_params[:group_id], post_type: 'event_shared',
                                                                                  shared_event_id: @event[:id]))
    render json: @status, serializer: REST::StatusSerializer
  end

  def destroy
    authorize @event, :update?
    Status.where(shared_event_id: @event.id).update(shared_event_id: nil, source_deleted: true)
    @event.discard!
    DeleteEventWorker.perform_async(@event.id)
    @event.destroy
    render_empty_success
  end

  private

  def set_event
    @event = Event.find_by!(id: params[:id])
  end

  def event_params
    new_params = params.permit(:title, :description, :requirement, :category_id, :event_category_id, :avatar_status, :visibility,
                               :start_time, :end_time, :group_id, :page_id, :page_owner_id, :address, location: [:lat, :lng])
    new_params
  end

  def share_params
    params.permit(:group_id, :page_id, :status,
                  :spoiler_text,
                  :visibility)
  end

  def set_media
    if params[:banner]
      @media_attachment = if params[:banner][:id]
                            MediaAttachment.find(params[:banner][:id])
                          else
                            current_account.media_attachments.create!(file: params[:banner][:file], show_url: params[:banner][:show_url])
                          end

      if @media_attachment.status_media&.post_type == 'event_banner' && @media_attachment.status_media&.event_id == @event.id
        @status_banner = @media_attachment.status_media
        @status_banner.update(updated_at: Time.now.utc)
      else
        if @media_attachment.status_media
          dup_media = @media_attachment.dup
          dup_media.status_id = nil
          dup_media.status_media_id = nil
          dup_media.file = @media_attachment.file
          dup_media.save
          @media_attachment = dup_media
        end
        @status_banner = create_status([@media_attachment[:id]], :event_banner, params[:banner][:status])
      end

      @media_attachment.update(status: @status_banner, status_media: @status_banner, description: params[:banner][:status], show_url: params[:banner][:show_url])
      @status_banner
    end
  end

  def event_in_the_past?
    params['start_time'].present? && Time.zone.parse(params['start_time']) <= Time.zone.now + MIN_START_TIME_OFFSET
  end

  def validate_event_host_added?
    if params[:event_host_added].present?
      target_account_ids = params[:event_host_added]
      inactive_accounts = Account.where(id: target_account_ids, locked: true).pluck(:id)
      if inactive_accounts.present?
        raise Mastodon::ValidationError, 'Một số tài khoản đã khóa'
      end
    end
  end

  def create_status(media_ids, post_type, status)
    PostStatusService.new.call(
      current_user.account,
      text: status,
      media_ids: media_ids,
      visibility: params[:visibility],
      with_rate_limit: true,
      post_type: post_type,
      event_id: @event[:id],
      page_owner_id: params[:page_owner_id]
    )
  end
end
