# frozen_string_literal: true
class Api::V1::CampaignsController < Api::BaseController
  include Authorization
  include RoutingHelper
  before_action :require_user!
  before_action :set_campaign, only: [:show]
  MIN_START_TIME_OFFSET = 5.minutes.freeze

  def index
    @list_campaign = load_campaigns
    render json: @list_campaign, adapter: :json, each_serializer: REST::Marketplace::CampaignSerializer, root: 'data', meta: { total: @list_campaign.count }
  end

  def show
    render json: @campaign, serializer: REST::Marketplace::DetailCampaignSerializer
  end

  def create
    if campaign_in_the_past?
      raise Mastodon::ValidationError, 'Thời gian bắt đầu chiến dịch phải muộn hơn 5 phút kể từ thời điểm hiện tại'
    end
    start_date = Time.zone.parse(campaign_params[:start_date])
    due_date = Time.zone.parse(campaign_params[:due_date])

    if Campaign.exists?(page_id: campaign_params[:page_id], campaign_type: 'shop_campaign', start_date: start_date..due_date)
      raise Mastodon::ValidationError, 'Chiến dịch của cửa hàng trùng thời gian với một chiến dịch khác'
    end

    @banner = set_banner
    @campaign = Campaign.create!(campaign_params.merge(account_id: current_account.id, status: 'upcoming', first_banner: @banner))
    render json: @campaign, serializer: REST::Marketplace::CampaignSerializer
  end

  private

  def set_campaign
    @campaign = Campaign.find_by(id: params[:id])
  end

  def campaign_params
    params.permit(:title, :page_id, :start_date, :due_date, :description, :banner, :banner_id_2, :banner_id_3)
  end

  def load_campaigns
    cached_campaigns
  end

  def cached_campaigns
    @campaigns = Campaign.order(position: :asc)
    @campaigns = @campaigns.merge(Campaign.search_by_title(params[:q])) if params[:q]
    @campaigns = @campaigns.merge(Campaign.where(status: params[:status])) if params[:status]
    @campaigns = @campaigns.merge(Campaign.where(campaign_type: params[:campaign_type])) if params[:campaign_type]
    if params[:time] == 'past'
      @campaigns = @campaigns.merge(Campaign.where(due_date: Time.zone.at(0)..Time.zone.now))
    elsif params[:time] == 'upcoming'
      @campaigns = @campaigns.merge(Campaign.where(start_date: Time.zone.now..DateTime::Infinity.new))
    elsif params[:time] == 'now'
      @campaigns = @campaigns.merge(Campaign.where(start_date: Time.zone.at(0)..Time.zone.now, due_date: Time.zone.now..DateTime::Infinity.new))
    elsif params[:day].present?
      day = Time.zone.parse(params[:day])
      start_of_day = day.beginning_of_day
      end_of_day = day.end_of_day
      @campaigns = @campaigns.merge(Campaign.where(start_date: start_of_day..end_of_day))
    end

    cache_collection_paginated_by_id(
      @campaigns,
      Campaign,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id)
    )
  end

  def campaign_in_the_past?
    params['start_date'].present? && Time.zone.parse(params['start_date']) <= Time.zone.now + MIN_START_TIME_OFFSET
  end

  def set_banner
    if params[:banner]
      media = MediaAttachment.find_by!(account: current_account, id: params[:banner][:id])
      banner_url = full_asset_url(media.file.url(:original))
      media.update!(show_url: banner_url)
      media
    end
  end
end
