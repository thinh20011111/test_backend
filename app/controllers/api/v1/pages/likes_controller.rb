# frozen_string_literal: true

class Api::V1::Pages::LikesController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_page

  def show
    @page_likes = load_accounts
    render json: @page_likes, adapter: :json, each_serializer: REST::Lightweight::PageLikeSerializer
  end

  def create
    page_like_count = PageLike.where(account_id: current_account.id).count(:page_id)
    if page_like_count >= 5000
      raise Mastodon::ValidationError, 'Tài khoản của bạn đã đạt tối đa số lượng 5000 page có thể thích.'
    end
    PageLike.create(account: current_account, page: @page)
    FollowPageService.new.call(current_user.account, @page)
    render_empty_success
  end

  def unlikes
    PageLike.where(account: current_account, page: @page).destroy_all
    UnfollowPageService.new.call(current_account, @page)
    render_empty_success
  end

  private

  def set_page
    @page = Page.find(params[:page_id])
  end

  def load_accounts
    page_likes = PageLike.joins(:account).where(page: @page).reorder(:id)
    page_likes = page_likes.merge(Account.search_by_name(params[:keyword])) if params[:keyword]
    page_likes = page_likes.merge(Account.excluded_page_account(@page)) if truthy_param?(:excluded_page_account)
    page_likes.paginate_by_max_id(limit_param(DEFAULT_ACCOUNTS_LIMIT), params[:max_id], params[:since_id], :id)
  end
end
