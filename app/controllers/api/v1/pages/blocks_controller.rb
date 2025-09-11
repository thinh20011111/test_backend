# frozen_string_literal: true

class Api::V1::Pages::BlocksController < Api::BaseController
  include Authorization

  before_action :require_user!
  before_action :set_page
  before_action :set_blocks, only: [:index]
  before_action :set_block, only: [:update]

  def create
    authorize @page, :page_admin_or_staff?
    @check_page_account = PageAccount.where(account_id: blocks_params[:target_account_ids], page: @page)
    raise Mastodon::NotPermittedError unless @check_page_account.blank?
    blocks_params[:target_account_ids].each do |target_account_id|
      raise Mastodon::NotPermittedError if target_account_id == current_account[:id].to_s
      @block = PageBlock.where(target_account_id: target_account_id, page: @page).first
      if @block.nil?
        @block = PageBlock.create!(target_account_id: target_account_id, account: current_account, page: @page)
      end
      target_account = Account.find_by!(id: target_account_id)
      UnfollowPageService.new.call(target_account, @page)
      SuggestionManager.instance.unpush_from_suggestion(target_account, @page, 'page')
      UserRedisSearch.block_page(target_account_id, @page.id)
    end
    render_empty_success
  end

  def index
    authorize @page, :page_admin_or_staff?
    render json: @blocks, each_serializer: REST::Page::PageBlockSerializer
  end

  def destroy
    authorize @page, :page_admin_or_staff?
    @blocks = PageBlock.where(target_account_id: blocks_params[:target_account_ids]).destroy_all
    render_empty_success
  end

  private

  def set_page
    @page = Page.find(params[:page_id])
  end

  def set_block
    @block = PageBlock.find(params[:id])
  end

  def set_blocks
    scope = @page.page_blocks.includes([:account, :target_account])
    scope = scope.where(target_account: Account.search_by_name(params[:keyword])) if params[:keyword]
    @blocks = scope.page(params[:page])
  end

  def blocks_params
    params.permit(target_account_ids: [])
  end
end
