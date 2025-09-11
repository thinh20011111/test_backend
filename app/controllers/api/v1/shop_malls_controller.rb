class Api::V1::ShopMallsController < Api::BaseController
  PAGES_PER_PAGE = 50

  include Authorization
  before_action -> { doorkeeper_authorize! :write }, except: [:index, :show, :linked_groups]

  before_action :require_user!

  def index
    @pages = load_pages
    @pages = cache_collection(@pages, Page, [:avatar_media])
    render json: @pages, each_serializer: REST::Page::ShopMallSerializer
  end

  private

  def load_pages
    cached_pages
  end

  def cached_pages
    @pages = Page.where(status: :active, shop_mall: true)
                 .where.not(id: current_account.excluded_from_timeline_page_ids)
                 .where('products_count > 0').limit(20).order(id: :desc)
    #  .where(Account.where('pages.account_id = accounts.id AND accounts.suspended_at IS NULL AND accounts.locked = false').select(1).arel.exists)
  end
end
