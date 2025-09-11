# frozen_string_literal: true
class Api::Admin::CampaignsController < Api::BaseController
  include Authorization
  include RoutingHelper
  MIN_START_TIME_OFFSET = 5.minutes.freeze
  before_action :require_user!
  before_action :check_staff!, except: [:index, :show]
  before_action :set_campaign, only: [:show, :update, :destroy]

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

    if campaign_params[:campaign_type] == 'flash_sale' && Campaign.exists?(campaign_type: 'flash_sale', start_date: start_date..due_date)
      raise Mastodon::ValidationError, 'Chiến dịch flash sale trùng thời gian với một chiến dịch khác'
    end

    @banner = set_banner
    @campaign = Campaign.create!(campaign_params.merge(account_id: current_account.id, status: 'upcoming', first_banner: @banner))
    render json: @campaign, serializer: REST::Marketplace::CampaignSerializer
  end

  def update
    campaign_params.delete(:start_date)
    campaign_params.delete(:due_date)
    update_params = campaign_params
    if params[:banner].present? && params[:banner][:id].to_i != @campaign.banner_id
      @banner = set_banner
      update_params = update_params.merge(banner: @banner)
    end
    if campaign_params[:campaign_type] == 'flash_sale' && Campaign.exists?(campaign_type: 'flash_sale', start_date: campaign_params[:start_date]..campaign_params[:due_date])
      raise Mastodon::ValidationError, 'Chiến dịch flash sale trung thời gian với một chiến dịch khác'
    end
    @campaign.update!(update_params)

    render json: @campaign, serializer: REST::Marketplace::CampaignSerializer
  end

  def destroy
    @campaign.destroy!
    render_empty_success
  end

  private

  def set_campaign
    @campaign = Campaign.find_by!(id: params[:id])
  end

  def campaign_params
    params.permit(:title, :start_date, :due_date, :description, :campaign_type, :banner, :banner_id_2, :banner_id_3)
  end

  def load_campaigns
    cached_campaigns
  end

  def cached_campaigns
    @campaigns = Campaign.order(id: :desc)
    @campaigns = @campaigns.merge(Campaign.search_by_title(params[:q])) if params[:q]
    if params[:time] == 'past'
      @campaigns = @campaigns.merge(Campaign.where(due_date: Time.zone.at(0)..Time.zone.now))
    elsif params[:time] == 'upcoming'
      @campaigns = @campaigns.merge(Campaign.where(start_date: Time.zone.now..DateTime::Infinity.new))
    elsif params[:time] == 'now'
      @campaigns = @campaigns.merge(Campaign.where(start_date: Time.zone.at(0)..Time.zone.now, due_date: Time.zone.now..DateTime::Infinity.new))
    end

    cache_collection_paginated_by_id(
      @campaigns,
      Campaign,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id)
    )
  end

  def set_banner
    if params[:banner]
      media = MediaAttachment.find_by!(account: current_account, id: params[:banner][:id])
      media.update!(attachment_linked: true)
      media
    end
  end

  def campaign_in_the_past?
    params['start_date'].present? && Time.zone.parse(params['start_date']) <= Time.zone.now + MIN_START_TIME_OFFSET
  end
end
