# frozen_string_literal: true

class Api::V1::StatusesController < Api::BaseController
  include Authorization
  include SuggestionCommentFavouriteControllerConcern
  before_action -> { authorize_if_got_token! :read, :'read:statuses' }, except: [:create, :destroy, :update_safe_guard]
  before_action -> { doorkeeper_authorize! :write, :'write:statuses' }, only:   [:create, :destroy]
  before_action :require_user!, except:  [:show, :context, :update_safe_guard]
  before_action :set_status, only:       [:show, :context, :mentions, :complete_target, :unmentions, :comment_display_name]
  before_action :set_thread, only:       [:create]

  override_rate_limit_headers :create, family: :statuses

  # This API was originally unlimited, pagination cannot be introduced without
  # breaking backwards-compatibility. Arbitrarily high number to cover most
  # conversations as quasi-unlimited, it would be too much work to render more
  # than this anyway
  CONTEXT_LIMIT = 4_096

  def show
    @status = cache_collection([@status], Status).first

    @parent_status = Status.find_by(id: @status.in_reply_to_id)
    if @status.group_id
      @group = Group.find(@status.group_id)
    elsif @parent_status.present?
      group_id = @parent_status&.group_id
      if group_id.present?
        @group = Group.find(group_id)
      end
    end
    status_media_ids = @status.media_attachments.pluck(:status_media_id)

    render json: @status, serializer: REST::StatusSerializer,
           page_relationships: PageRelationshipsPresenter.new([@status[:page_id], @status[:shared_page_id], @status[:share_status_page_id]].compact, current_account.id),
           group_relationships: GroupRelationshipsPresenter.new([@status[:shared_group_id], @status[:group_id]].compact, current_account.id),
           event_relationships: EventRelationshipsPresenter.new([@status[:shared_event_id]].compact, current_account.id),
           course_relationships: CourseRelationshipsPresenter.new([@status[:shared_course_id]].compact, current_account.id),
           project_relationships: ProjectRelationshipsPresenter.new([@status[:shared_project_id]].compact, current_account.id),
           recruit_relationships: RecruitRelationshipsPresenter.new([@status[:shared_recruit_id]].compact, current_account.id),
           status_relationships: StatusRelationshipsPresenter.new([@status.id] + [@status.reblog_of_id].compact + status_media_ids.compact, current_account.id),
           group_account_relationships: @group.present? ? GroupAccountRelationshipsPresenter.new([@status.account_id], @group.id) : nil,
           account_relationships: AccountRelationshipsPresenter.new([@status.share_status_account_id, @status.account_id, @status&.reblog&.account&.id].compact + @status.status_tags.map(&:entity_id), current_account.id),
           page_owner_id: params[:page_owner_id],
           favourites: suggestion_favourites([@status.id])
  end

  def show_post
    @status = Status.where(post_id: params[:post_id], created_at: 2.weeks.ago...Time.now.utc).first
    if !@status
      render json: {}
    else
      render json: @status, serializer: REST::StatusSerializer
    end
  end

  def show_count
    @status = Status.find(params[:status_id])
    @status_stat = @status.status_stat

    if @status_stat.nil?
      render json: {}
    else
      render json: @status_stat, only: [:replies_count, :reblogs_count, :favourites_count]
    end
  end

  def context
    ancestors_results   = @status.in_reply_to_id.nil? ? [] : @status.ancestors(CONTEXT_LIMIT, current_account)
    descendants_results = @status.descendants(CONTEXT_LIMIT, current_account)
    loaded_ancestors    = cache_collection(ancestors_results, Status)
    loaded_descendants  = cache_collection(descendants_results, Status)

    @context = Context.new(ancestors: loaded_ancestors, descendants: loaded_descendants)
    statuses = [@status] + @context.ancestors + @context.descendants

    render json: @context, serializer: REST::ContextSerializer, status_relationships: StatusRelationshipsPresenter.new(statuses.pluck(:id), current_user&.account_id)
  end

  def create
    if status_params[:post_type] && !%w(question moment watch target livestream default).include?(status_params[:post_type])
      raise Mastodon::ValidationError, 'post_type không hợp lệ'
    end
    if status_params[:event_id] && (status_params[:page_id] || status_params[:group_id])
      raise Mastodon::ValidationError, 'page_id or group_id must be null'
    end

    if status_params[:in_reply_to_id].present?
      raise Mastodon::ValidationError, 'Dữ liệu không hợp lệ'
    end

    if (page_id = status_params[:page_id] || status_params[:page_owner_id]).present?
      @page = Page.find_by!(id: page_id)
      if @page.status == 'locked'
        raise Mastodon::ValidationError, 'Trang của bạn đã khóa. Vui lòng mở lại trang trong cài đặt.'
      end
      authorize @page, :can_crate_object?
    end
    if (group_id = status_params[:group_id]).present?
      @group = Rails.cache.fetch("group-#{group_id}") { Group.find_by!(id: group_id) }
      authorize @group, :is_locked?
    end
    if status_params[:mention_ids] && status_params[:mention_ids].count > 20
      raise Mastodon::ValidationError, 'Bạn chỉ có thể gắn thẻ tối đa 20 bạn bè.'
    end
    if status_params[:media_ids] && status_params[:media_ids].count > 20
      raise Mastodon::ValidationError, 'Bạn chỉ có thể đăng tối đa 20 ảnh/video trong 1 bài viết'
    end

    if status_params[:media_ids].present? && status_params[:in_reply_to_id].present?
      media = MediaAttachment.find_by(id: status_params[:media_ids])
      if media.present? && media.file.size > 25 * 1024 * 1024
        raise Mastodon::ValidationError, 'Dung lượng video tối đa là 25Mb'
      end
    end

    share_product_or_course = if status_params[:shared_product_id].present?
                                url = URI.parse("#{ENV['END_POINT_MARKETPLACE']}/api/v1/products/#{status_params[:shared_product_id]}/detail")
                                token = doorkeeper_token.token
                                response = HTTP.headers('Authorization' => 'Bearer ' + token).get(url)
                                unless response.code == 200
                                  raise Mastodon::ValidationError, 'Có lỗi xảy ra, vui lòng thử lại sau.'
                                end
                                JSON.parse(response.body)
                              elsif status_params[:shared_course_id].present?
                                url = URI.parse("#{ENV['END_POINT_MARKETPLACE']}/api/v1/courses/#{status_params[:shared_course_id]}/detail")
                                token = doorkeeper_token.token
                                response = HTTP.headers('Authorization' => 'Bearer ' + token).get(url)
                                unless response.code == 200
                                  raise Mastodon::ValidationError, 'Có lỗi xảy ra, vui lòng thử lại sau.'
                                end
                                JSON.parse(response.body)
                              end
    @status = if status_params[:reblog_of_id].blank?
                PostStatusService.new.call(current_user.account,
                                           text: status_params[:status],
                                           thread: @thread,
                                           media_ids: status_params[:media_ids],
                                           sensitive: status_params[:sensitive],
                                           spoiler_text: status_params[:spoiler_text],
                                           visibility: status_params[:visibility],
                                           scheduled_at: status_params[:scheduled_at],
                                           application: doorkeeper_token.application,
                                           poll: status_params[:poll],
                                           status_question: status_params[:status_question],
                                           status_target: status_params[:status_target],
                                           idempotency: request.headers['Idempotency-Key'],
                                           group_id: status_params[:group_id],
                                           page_id: status_params[:page_id],
                                           extra_body: status_params[:extra_body],
                                           status_background_id: status_params[:status_background_id],
                                           status_activity_id: status_params[:status_activity_id],
                                           tagable_page_id: status_params[:tagable_page_id],
                                           place_id: status_params[:place_id],
                                           life_event: status_params[:life_event],
                                           mention_ids: status_params[:mention_ids],
                                           tags: status_params[:tags],
                                           post_type: status_params[:post_type],
                                           event_id: status_params[:event_id],
                                           project_id: status_params[:project_id],
                                           page_owner_id: status_params[:page_owner_id],
                                           series_id: status_params[:series_id],
                                           shared_event_id: status_params[:shared_event_id],
                                           shared_project_id: status_params[:shared_project_id],
                                           shared_recruit_id: status_params[:shared_recruit_id],
                                           course_id: status_params[:course_id],
                                           share_product_or_course: share_product_or_course,
                                           shared_page_id: status_params[:shared_page_id],
                                           shared_group_id: status_params[:shared_group_id],
                                           shared_music_id: status_params[:shared_music_id],
                                           shared_product_id: status_params[:shared_product_id],
                                           shared_course_id: status_params[:shared_course_id],
                                           target_account_id: status_params[:target_account_id],
                                           post_id: status_params[:post_id],
                                           backdated_time: status_params[:backdated_time],
                                           with_rate_limit: true)
              else
                @reblog = Rails.cache.fetch("statuses/#{status_params[:reblog_of_id]}") { Status.find(status_params[:reblog_of_id]) }

                ReblogService.new.call(current_account, @reblog, reblog_params)
              end

    if status_params[:course_id].present? && @status.present?
      CourseNotificationWorker.perform_async(status_params[:course_id], @status.account_id, @status.id)
    end

    unless @status.is_a?(ScheduledStatus)
      # schedule status không có event_id, thread, conversation_id
      if @status.event_id.present? && @status.present?
        EventNotificationAdminWorker.perform_async(@status.event_id, @status.id, :event)
      elsif @status.present? && @status.thread.present? && @status.thread.event_id.present?
        EventNotificationAdminWorker.perform_async(@status.thread.event_id, @status.id, :comment)
      end
      # unless Status.where(conversation_id: @status.conversation_id, account_id: @status.account_id).offset(1).exists?
      #   Status.where(conversation_id: @status.conversation_id).reorder(created_at: :asc).first.status_stat&.increment!('engagement')
      # end
      if @status.shared_event_id.present? && @status.group_id.present?
        @status.shared_event.increment!(:shared_event_to_group_count)
      end
    end
    if status_params[:project_id].present? && @status.present?
      @project = Project.find_by(id: status_params[:project_id])
      ProjectNotificationAdminWorker.perform_async(@project.id, @status.id, :project)
    end

    if @status.reply?
      response = REST::CreatedStatusSerializer.new(@status, uuid: params[:id],
                 status_params: status_params,
                 page_relationships: PageRelationshipsPresenter.new([status_params[:shared_page_id], status_params[:page_id]].compact, current_account[:id]),
                 group_relationships: GroupRelationshipsPresenter.new([status_params[:shared_group_id], status_params[:group_id]].compact, current_account[:id])).to_json
      @payload = Oj.dump(event: :update, payload: response)
      streaming_redis = Redis.new(REDIS_STREAMING_PARAMS)
      streaming_redis.publish("comment:#{@status.in_reply_to_id}", @payload)
      return render json: response
    end

    if status_params[:tags].present?
      list_account_tags = status_params[:tags].select { |item| item['entity_type'] == 'Account' }.map { |item| item['entity_id'] }
    end

    render json: @status, serializer: @status.is_a?(ScheduledStatus) ? REST::ScheduledStatusSerializer : REST::CreatedStatusSerializer,
           uuid: params[:id],
           page_relationships: PageRelationshipsPresenter.new([status_params[:shared_page_id], status_params[:page_id]].compact, current_account[:id]),
           group_relationships: GroupRelationshipsPresenter.new([status_params[:shared_group_id], status_params[:group_id]].compact, current_account[:id]),
           account_relationships: AccountRelationshipsPresenter.new([*status_params[:mention_ids], *list_account_tags].compact, current_account[:id]),
           project_relationships: ProjectRelationshipsPresenter.new([status_params[:shared_project_id], status_params[:project_id]].compact, current_account[:id]),
           status_params: status_params
  end

  def update
    @status = Status.find(params[:id])
    if status_params[:backdated_time] && Time.zone.parse(status_params[:backdated_time]) > @status.created_at
      raise Mastodon::ValidationError, 'Ngày không hợp lệ'
    end

    if status_params[:mention_ids] && status_params[:mention_ids].count > 20
      raise Mastodon::ValidationError, 'Bạn chỉ có thể gắn thẻ tối đa 20 bạn bè.'
    end

    if status_params[:media_ids] && status_params[:media_ids].count > 20
      raise Mastodon::ValidationError, 'Bạn chỉ có thể đăng tối đa 20 ảnh/video trong 1 bài viết'
    end

    if @status.group_id && status_params[:visibility].present? && status_params[:visibility] != 'public'
      raise Mastodon::ValidationError, 'Không được chỉnh sửa quyền riêng tư bài viết trong nhóm'
    end

    authorize @status, :update?
    @status = EditStatusService.new.call(@status,
                                         backdated_time: status_params[:backdated_time],
                                         text: status_params[:status],
                                         media_ids: status_params[:media_ids],
                                         sensitive: status_params[:sensitive],
                                         spoiler_text: status_params[:spoiler_text],
                                         visibility: status_params[:visibility],
                                         application: doorkeeper_token.application,
                                         idempotency: request.headers['Idempotency-Key'],
                                         extra_body: status_params[:extra_body],
                                         status_background_id: status_params[:status_background_id],
                                         place_id: status_params[:place_id],
                                         status_activity_id: status_params[:status_activity_id],
                                         tagable_page_id: status_params[:tagable_page_id],
                                         mention_ids:  status_params[:mention_ids],
                                         tags:  status_params[:tags],
                                         off_comment:  status_params[:off_comment],
                                         comment_moderation:  status_params[:comment_moderation],
                                         hidden: status_params[:hidden],
                                         life_event: status_params[:life_event],
                                         params: params)
    if status_params[:visibility] == 'private'
      Notification.where(source_id: params[:id], source_type: 'Status').where.not(account_id: @status.account_id).delete_all
    end
    @status&.status_media&.update(description: status_params[:status])
    render json: @status, serializer: REST::StatusSerializer
  end

  def mentions
    accounts = Account.where(id: @status.active_mentions.pluck(:account_id) - current_account.excluded_from_timeline_account_ids)
                      .includes(:user, :account_stat, :status_earn_money,
                                status_identity_verification: [:identity_card_front, :identity_card_back, :identity_verification_video],
                                banner: [status_media: [:status_stat]], avatar_media: [:frame, status_media: [:status_stat]])
    render json: accounts, each_serializer: REST::AccountSerializer,
           account_relationships: AccountRelationshipsPresenter.new(accounts.pluck(:id), current_account.id)
  end

  def comment_display_name
    @comment_display_name = Account.includes(:statuses).where(statuses: { in_reply_to_id: @status.id }).pluck(:display_name).uniq
    count = @comment_display_name.count
    render json: { comment_display_name: @comment_display_name.take(10), count: count }
  end

  def complete_target
    return ActiveRecord::RecordNotFound if @status.status_target.nil?
    @status.status_target.update(target_status: 'completed')
    RedistributionWorker.perform_async(@status.id) if @status.status_target.previous_changes[:target_status].present?
    render json: @status, serializer: REST::StatusSerializer
  end

  def destroy
    @status = Status.includes([:replies, :status_media]).find(params[:id])
    authorize @status, :destroy?
    if @status.post_type == 'moment'
      @status.account.account_stat&.decrement!(:moments_count)
    end
    DestroyStatusService.new.call(@status)
    RemovalWorker.perform_async(@status.id)
    render json: @status, serializer: REST::StatusSerializer, source_requested: true
  end

  def unmentions
    authorize @status, :mention?
    @status.mentions.where(account_id: current_account.id).destroy_all
    status_tag = @status.status_tags.where(entity: current_account).first
    status_tag&.update!(silent: true, mentions_status: :rejected)
    content = @status.content.gsub("[#{current_account.id}]", '')
    if @status.mentions.empty? && content.strip.empty?
      DestroyStatusService.new.call(@status)
    elsif @status.content.include?("[#{current_account.id}]")
      @status.update(text: @status.content.gsub("[#{current_account.id}]", current_account.display_name))
    else
      @status.touch
    end
    AllowNotificationPost.create(status_id: @status.id, account_id: current_account.id, allow: false)
    render json: @status, serializer: REST::StatusSerializer
  end

  def update_safe_guard
    status_id = params[:id]
    @status = Rails.cache.fetch("statuses/#{params[:id]}", expires_in: ENV.fetch('POST_CACHE_DURATION', 12.hours)) { Status.kept.with_includes.find(params[:id]) }
    if params[:status] == 'safe'
      Rails.cache.write("statuses/#{status_id}", Status.with_includes.find(status_id), expires_in: ENV.fetch('POST_CACHE_DURATION', 12.hours))
      # DistributionWorker.perform_async(@status.id)
      FanOutOnWriteService.new.call(@status)
    else
      @status.update!(post_category_id: Status::CATEGORY_DOC_HAI)
    end
    StatusesIndex.import! @status
    render_empty_success
  end

  private

  def set_status
    @status = Rails.cache.fetch("statuses/#{params[:id]}", expires_in: ENV.fetch('POST_CACHE_DURATION', 12.hours)) { Status.kept.with_includes.find(params[:id]) }
    authorize @status, :show?
  rescue ActiveRecord::RecordNotFound
    raise Mastodon::RecordNotFound
  rescue Mastodon::NotPermittedError
    raise Mastodon::NotPermittedError
  end

  def set_thread
    @thread = status_params[:in_reply_to_id].blank? ? nil : Rails.cache.fetch("statuses/#{status_params[:in_reply_to_id]}") { Status.with_includes.find(status_params[:in_reply_to_id]) }
    raise Mastodon::NotPermittedError if @thread && @thread.group_id.present? && @thread.in_reply_to_id.present? && current_account.excluded_from_timeline_account_ids.include?(@thread.account_id)
  rescue ActiveRecord::RecordNotFound
    render json: { error: I18n.t('statuses.errors.in_reply_not_found') }, status: 404
  end

  def status_params
    params.permit(
      :backdated_time,
      :status,
      :in_reply_to_id,
      :sensitive,
      :spoiler_text,
      :visibility,
      :scheduled_at,
      :status_background_id,
      :place_id,
      :status_activity_id,
      :tagable_page_id,
      :status_emoji_id,
      :group_id,
      :page_id,
      :reblog_of_id,
      :post_type,
      :livestream_type,
      :event_id,
      :project_id,
      :page_owner_id,
      :series_id,
      :shared_page_id,
      :shared_group_id,
      :shared_event_id,
      :shared_project_id,
      :shared_recruit_id,
      :course_id,
      :shared_course_id,
      :shared_product_id,
      :target_account_id,
      :shared_music_id,
      :off_comment,
      :comment_moderation,
      :hidden,
      :post_id,
      :created_at,
      extra_body: [
        :title,
        :description,
        :url,
        :link,
      ],
      media_ids: [],
      mention_ids: [],
      tags: [:entity_id, :entity_type, :position],
      poll: [
        :multiple,
        :hide_totals,
        :expires_in,
        options: [],
      ],
      life_event: [
        :id,
        :name,
        :place_id,
        :start_date,
        :end_date,
        :partner_id,
        :life_event_category_id,
        :default_media_url,
        :school_type,
        :icon_url,
        :page_id,
        :company,
        :position,
        :city,
        :description,
        :currently,
        :visibility,
        :concentration1,
        :concentration2,
        :concentration3,
        :attended_for,
        :degree,
      ],
      status_question: [
        :content,
        :color,
      ],
      status_target: [
        :content,
        :color,
      ]
    )
  end

  def reblog_params
    params.permit(
      :status,
      :in_reply_to_id,
      :spoiler_text,
      :visibility,
      :place_id,
      :status_activity_id,
      :tagable_page_id,
      :tagable_page_id,
      :status_emoji_id,
      :group_id,
      :page_id,
      :page_owner_id,
      :target_account_id,
      mention_ids: [],
      tags: [:entity_id, :entity_type, :position]
    )
  end

  def pagination_params(core_params)
    params.slice(:limit).permit(:limit).merge(core_params)
  end
end
