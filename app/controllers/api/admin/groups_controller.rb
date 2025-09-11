# frozen_string_literal: true

class Api::Admin::GroupsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :check_staff!

  def index
    @query_group = Group.order(id: :desc)

    if params[:q].present?
      @query_group = @query_group.where(id: Group.search_by_title(params[:q]).select(:id) + [params[:q]])
    end
    if params[:start_date].present? && params[:end_date].present?
      start_date = Time.zone.parse(params[:start_date]).beginning_of_day
      end_date = Time.zone.parse(params[:end_date]).end_of_day
      @query_group = @query_group.where(created_at: start_date..end_date)
    end
    includes = [account: [:account_setting, avatar_media: [:frame]]]
    total = @query_group.count
    @query_group = @query_group.includes(includes).page(params[:page]).per(limit_param(20))

    render json: @query_group, adapter: :json, each_serializer: REST::Admin::Lightweight::GroupSerializer,
           root: 'data', meta: { total: total }
  end
end
