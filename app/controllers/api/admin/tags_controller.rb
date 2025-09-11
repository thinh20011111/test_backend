# frozen_string_literal: true
class Api::Admin::TagsController < Api::BaseController
  before_action :set_tag, only: [:show, :update]
  before_action :check_staff!

  def index
    @list_tag = load_tag.page(params[:page]).per(limit_param(20))
    @tags = cache_collection(@list_tag, Tag)

    render json: @tags, adapter: :json, each_serializer: REST::Admin::TagSerializer,
           root: 'data', meta: { total: load_tag.count },
           current_account: current_account
  end

  def show
    @time_period = (6.days.ago.to_date...Time.now.utc.to_date)
    render json: @tag, serializer: REST::Admin::TagSerializer
  end

  def update
    @tag.update(tag_params.merge(reviewed_at: Time.now.utc, account_approve_id: current_account.id))
    render json: @tag, serializer: REST::Admin::TagSerializer
  end

  private

  def set_tag
    @tag = Tag.find(params[:id])
  end

  def load_tag
    @list_tag = if params[:status] == 'pending_review'
                  Tag.pending_review
                elsif params[:status] == 'approved'
                  Tag.trendable
                elsif params[:status] == 'rejected'
                  Tag.not_trendable
                else
                  Tag.order(id: :desc)
                end
    @list_tag = @list_tag.merge(Tag.where(id: params[:id])) if params[:id]
    @list_tag = @list_tag.merge(Tag.search_by_title(params[:q])) if params[:q]
    @list_tag = @list_tag.merge(Tag.where(account_approve_id: params[:account_approve_id])) if params[:account_approve_id]
    @list_tag
  end

  def tag_params
    params.permit(:trendable, :usable, :listable)
  end
end
