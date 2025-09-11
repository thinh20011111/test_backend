# frozen_string_literal: true

class Api::V1::CommentsController < Api::BaseController
  include Authorization

  before_action :set_status, only: [:show]
  after_action :insert_pagination_headers, only: :show

  COMMENT_SORTING_TYPE_NEWEST = 'newest'
  COMMENT_SORTING_TYPE_OLDEST = 'oldest'
  COMMENT_SORTING_TYPE_TOP = 'most-liked'

  def show
    @comments = load_comments
    list_page_owner_id = @comments.pluck(:page_owner_id).compact.uniq
    account_ids = @comments.pluck(:account_id)
    render json: @comments,
           each_serializer: REST::StatusSerializer,
           status_relationships: StatusRelationshipsPresenter.new(@comments.pluck(:id), current_user&.account_id),
           page_relationships: PageRelationshipsPresenter.new(list_page_owner_id, current_account.id),
           group_account_relationships: @status.group_id.nil? ? nil : GroupAccountRelationshipsPresenter.new(account_ids, @status.group_id),
           account_relationships: AccountRelationshipsPresenter.new(account_ids, current_account.id)
  end

  private

  def load_comments
    return [] if @status.off_comment || @status.thread&.off_comment
    cache_collection paginated_comments, Status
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

    c = Status.unscoped.joins(:account).where(accounts: { locked: false })
    c = if @status.account_id == current_account.id || current_account.user&.admin?
          c.where(in_reply_to_id: @status.id)
        elsif @status.page_id.present?
          c.where(in_reply_to_id: @status.id).where.not(id: PageStatusAlert.where(page_id: @status.page_id).select(:status_id))
        elsif @status.group_id.present?
          c.where(in_reply_to_id: @status.id).where.not(id: GroupStatusAlert.where(group_id: @status.group_id).select(:status_id))
        else
          c.where(in_reply_to_id: @status.id)
        end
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
    if @status.reply || params[:sort_by] == COMMENT_SORTING_TYPE_NEWEST || params[:sort_by].empty? || params[:sort_by].nil?
      c = c.recent
      c = c.where(Status.arel_table[:id].lt(params[:max_id])) if params[:max_id]
      c = c.limit(limit)
    elsif params[:sort_by] == COMMENT_SORTING_TYPE_OLDEST
      c = c.oldest
      c = c.where(Status.arel_table[:id].gt(params[:max_id])) if params[:max_id]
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

  def insert_pagination_headers
    set_pagination_headers(next_path, prev_path)
  end

  def next_path
    unless @comments.empty?
      api_v1_comment_path pagination_params(max_id: pagination_max_id)
    end
  end

  def prev_path
    unless @comments.empty?
      api_v1_comment_path pagination_params(min_id: pagination_since_id)
    end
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
    @status = Status.find(params[:id])
    authorize @status, :show?
  rescue Mastodon::NotPermittedError
    raise ActiveRecord::RecordNotFound
  end
end
