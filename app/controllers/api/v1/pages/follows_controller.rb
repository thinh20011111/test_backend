# frozen_string_literal: true

class Api::V1::Pages::FollowsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_page

  def show
    @page_follows = load_accounts
    render json: @page_follows, adapter: :json, each_serializer: REST::Lightweight::PageFollowSerializer
  end

  def create
    FollowPageService.new.call(current_user.account, @page)
    render_empty_success
  end

  def unfollows
    UnfollowPageService.new.call(current_user.account, @page)
    render_empty_success
  end

  private

  def set_page
    @page = Page.find(params[:page_id])
  end

  def load_accounts
    page_query = PageFollow.joins(:account).where(page: @page).reorder(:id)
    page_query = page_query.merge(Account.search_by_name(params[:keyword])) if params[:keyword]
    page_query = page_query.merge(Account.excluded_page_account(@page)) if truthy_param?(:excluded_page_account)
    page_query.paginate_by_max_id(limit_param(DEFAULT_ACCOUNTS_LIMIT), params[:max_id], params[:since_id], :id)
  end
end
