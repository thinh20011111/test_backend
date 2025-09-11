# frozen_string_literal: true

class Api::V1::Statuses::CommentsController < Api::BaseController
  include Authorization
  before_action -> { doorkeeper_authorize! :write, :'write:mutes' }
  before_action :require_user!
  before_action :set_status
  after_action :publish_to_redis, only: [:create] # Đảm bảo chạy sau khi response được gửi

  COMMENT_SORTING_TYPE_NEWEST = 'newest'
  COMMENT_SORTING_TYPE_OLDEST = 'oldest'
  COMMENT_SORTING_TYPE_TOP = 'most-liked'

  def index
    @comments = load_comments
    list_page_owner_id = @comments.pluck(:page_owner_id).compact.uniq
    account_ids = @comments.pluck(:account_id)
    render json: @comments,
           each_serializer: REST::CommentSerializer,
           comment_relationships: CommentRelationshipsPresenter.new(@comments.pluck(:id), current_user&.account_id),
           page_relationships: PageRelationshipsPresenter.new(list_page_owner_id, current_account.id),
           group_account_relationships: @status.group_id.nil? ? nil : GroupAccountRelationshipsPresenter.new(account_ids, @status.group_id),
           account_relationships: AccountRelationshipsPresenter.new(account_ids, current_account.id)
  end

  def create
    @thread = comment_params[:in_reply_to_id].blank? ? nil : Comment.find(comment_params[:in_reply_to_id])

    authorize @thread, :show? if @thread

    if @status.page_id.present?
      @page = Rails.cache.fetch("page-#{@status.page_id}") { Page.find_by!(id: @status.page_id) }
      if @page.status == 'locked'
        raise Mastodon::ValidationError, 'Trang của bạn đã khóa. Vui lòng mở lại trang trong cài đặt.'
      end
      authorize @page, :can_crate_object?
    end

    authorize @status.group, :is_locked? if @status.group_id.present?

    if comment_params[:media_ids] && comment_params[:media_ids].count > 20
      raise Mastodon::ValidationError, 'Bạn chỉ có thể đăng tối đa 20 ảnh/video trong 1 bài viết'
    end

    if comment_params[:media_ids].present? && comment_params[:in_reply_to_id].present?
      media = MediaAttachment.find_by(id: comment_params[:media_ids])
      if media.present? && media.file.size > 25 * 1024 * 1024
        raise Mastodon::ValidationError, 'Dung lượng video tối đa là 25Mb'
      end
    end

    @comment = CreateCommentService.new.call(current_user.account,
                                             @status,
                                             text: comment_params[:status],
                                             thread: @thread,
                                             media_ids: comment_params[:media_ids],
                                             page_owner_id: comment_params[:page_owner_id],
                                             tags: comment_params[:tags],
                                             sensitive: comment_params[:sensitive],
                                             spoiler_text: comment_params[:spoiler_text],
                                             idempotency: request.headers['Idempotency-Key'],
                                             extra_body: comment_params[:extra_body])

    if comment_params[:tags].present?
      list_account_tags = comment_params[:tags].select { |item| item['entity_type'] == 'Account' }.map { |item| item['entity_id'] }
    end

    render json: @comment,
           uuid: params[:uuid],
           serializer: REST::CommentSerializer,
           comment_params: comment_params,
           page_relationships: PageRelationshipsPresenter.new([comment_params[:shared_page_id], comment_params[:page_id]].compact, current_account[:id]),
           group_relationships: GroupRelationshipsPresenter.new([comment_params[:shared_group_id], comment_params[:group_id]].compact, current_account[:id]),
           account_relationships: AccountRelationshipsPresenter.new([*comment_params[:mention_ids], *list_account_tags].compact, current_account[:id])
  end

  def update
    @comment = Comment.find(params[:id])

    if comment_params[:media_ids] && comment_params[:media_ids].count > 20
      raise Mastodon::ValidationError, 'Bạn chỉ có thể đăng tối đa 20 ảnh/video trong 1 bài viết'
    end

    authorize @comment, :update?
    @status = EditCommentService.new.call(@comment,
                                          text: comment_params[:status],
                                          media_ids: comment_params[:media_ids],
                                          sensitive: comment_params[:sensitive],
                                          extra_body: comment_params[:extra_body],
                                          tags:  comment_params[:tags],
                                          params: params)

    render json: @status, serializer: REST::CommentSerializer
  end

  def destroy
    @comment = Comment.includes([:replies, :comment_attachments]).find(params[:id])

    authorize @comment, :destroy?
    DestroyCommentService.new.call(@comment)
    RemovalCommentWorker.perform_async(@comment.id)
    render json: @comment, serializer: REST::CommentSerializer
  end

  private

  def publish_to_redis
    Rails.logger.info "Published to Redis: comment:#{@comment.id}"
    response_data = response.body # Lấy response JSON
    payload = Oj.dump(event: :update, payload: response_data)

    streaming_redis = Redis.new(REDIS_STREAMING_PARAMS)
    streaming_redis.publish("comment:#{@comment.id}", payload)
  end

  def load_comments
    return [] if @status.off_comment
    includes = [:comment_attachments, :comment_stats, account: [:account_setting, avatar_media: [:frame]],
    page_owner: [:avatar_media], comment_tags: [:entity]]
    cache_collection paginated_comments, Comment, includes
  end

  def paginated_comments
    if @status.reply
      # if reply just get all for now like normal
      return @status.descendants(512, current_account)
    end

    limit = 10
    # if params[:max_id] && params[:max_id].present?
    #   limit = DEFAULT_COMMENTS_LIMIT
    # end

    c = Comment.unscoped.joins(:account).where(accounts: { locked: false })
    # c = if @status.account_id == current_account.id || current_account.user&.admin?
    #       c.where(status_id: @status.id)
    #     elsif @status.page_id.present?
    #       # c.where(status_id: @status.id).where.not(id: PageStatusAlert.where(page_id: @status.page_id).select(:status_id))
    #     elsif @status.group_id.present?
    #       # c.where(status_id: @status.id).where.not(id: GroupStatusAlert.where(group_id: @status.group_id).select(:status_id))
    #     else
    #       c.where(status_id: @status.id)
    #     end
    c = c.where(status_id: @status.id)
    c = c.where('post_category_id IS DISTINCT FROM ?', Status::CATEGORY_DOC_HAI)
    c = c.where(in_reply_to_id: params[:in_reply_to_id])
    block_ids = current_account.excluded_from_timeline_account_ids
    if @status.group_id.present?
      unless @status.group.group_accounts.where(account_id: current_account.id, role: [:admin, :moderator]).exists?
        admin_ids = @status.group.group_accounts.where(role: [:admin, :moderator]).pluck(:account_id)
        c = c.where.not(account_id: block_ids - admin_ids)
      end
    else
      c = c.where.not(account_id: block_ids)
    end
    if @status.page_owner_id.present?
      c = c.where.not(account_id: PageBlock.where(page_id: @status.page_owner_id).select(:target_account_id))
    end
    c = c.where.not(page_owner_id: current_account.page_blocks.pluck(:page_id)).or(c.where(page_owner_id: nil))
    if @status.reply || params[:sort_by] == COMMENT_SORTING_TYPE_NEWEST || params[:sort_by].nil?
      c = c.recent
      c = c.where(Comment.arel_table[:id].lt(params[:max_id])) if params[:max_id]
      c = c.limit(limit)
    elsif params[:sort_by] == COMMENT_SORTING_TYPE_OLDEST
      c = c.oldest
      c = c.where(Comment.arel_table[:id].gt(params[:max_id])) if params[:max_id]
      c = c.limit(limit)
    elsif params[:sort_by] == COMMENT_SORTING_TYPE_TOP
      # use max_id as "page"
      page = 1
      if params[:max_id]
        page = params[:max_id].to_i
      end

      c = c.page(page)
      c = c.per(10) # needs to be the same for all pagination
      c = c.top
    end

    c
  end

  def pagination_max_id
    if params[:sort_by] == COMMENT_SORTING_TYPE_TOP
      if params[:max_id]
        page = params[:max_id].to_i
        page + 1
      else
        2
      end
    else
      @comments.last.id
    end
  end

  def pagination_since_id
    @comments.first.id
  end

  def pagination_params(core_params)
    params.slice(:limit, :sort_by).permit(:limit, :sort_by).merge(core_params)
  end

  def set_status
    @status = Status.find(params[:status_id])
    authorize @status, :show?
  end

  def comment_params
    params.permit(
      :status,
      :sensitive,
      :spoiler_text,
      :visibility,
      :in_reply_to_id,
      :page_owner_id,
      :hidden,
      extra_body: [
        :title,
        :description,
        :url,
        :link,
      ],
      media_ids: [],

      tags: [:entity_id, :entity_type]
    )
  end
end
