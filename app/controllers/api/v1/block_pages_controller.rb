# frozen_string_literal: true

class Api::V1::BlockPagesController < Api::BaseController
  before_action -> { doorkeeper_authorize! :follow, :'read:blocks' }
  before_action :require_user!
  before_action :set_block, only: [:destroy]

  def index
    @pages = load_pages.paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :page_id
    )
    render json: @pages, adapter: :json, each_serializer: REST::BlockPageSerializer, root: 'data', meta: { total: load_pages.count }
  end

  def create
    @page = Page.find(block_page_params['page_id'])
    if @page.page_accounts.where(account_id: current_account.id, role: [:admin, :moderator, :owner]).exists?
      raise Mastodon::ValidationError, 'Quản trị viên không thể chặn trang'
    end
    @block = current_account.block_pages.create!(block_page_params)
    UnfollowPageService.new.call(current_account, @page)
    UnmergePageWorker.perform_async(@page.id, current_account.id)
    PageLike.where(account: current_account, page: @page).destroy_all
    Distribution.find_by(entity_id: @page.id, account: current_account)&.destroy
    SearchHistory.where(account: current_account, entity_id: @page.id).destroy_all
    render json: @block, serializer: REST::BlockPageSerializer, page_relationships: relationships
  end

  def destroy
    @block.destroy!
    render_empty_success
  end

  private

  def set_block
    @block = current_account.block_pages.find_by!(page_id: params[:id])
  end

  def load_pages
    current_account.block_pages.includes(:page).reorder(page_id: :desc)
  end

  def block_page_params
    params.permit(:page_id)
  end

  def relationships(**options)
    tmp = []
    tmp << @page.id
    PageRelationshipsPresenter.new(tmp, current_user.account_id, **options)
  end
end
