class Api::Admin::MusicsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }
  before_action :require_user!
  before_action :set_music, only: [:show, :update]
  before_action :check_rejected_reason, only: [:update]

  def index
    @music = load_musics.page(params[:page]).per(limit_param(20))
    @music = cache_collection(@music, Music)
    render json: @music, adapter: :json, each_serializer: REST::Music::MusicSerializer,
           root: 'data', meta: { total: load_musics.count }
  end

  def show
    render json: @music, serializer: REST::Music::MusicSerializer
  end

  def update
    if @music.status == 'pending' && params[:status] == 'approved'
      @music.update!(status: :approved, note: params[:note], from_account_id: current_account.id, account_approve_id: current_account.id, approval_time: Time.zone.now)
      NotifyService.new.call(@music.account, :approved_music, @music)
      Chewy.strategy.current.update(MusicsIndex, [@music.id])
    elsif @music.status == 'pending' && params[:status] == 'rejected'
      @music.update!(status: :rejected, note: params[:note], from_account_id: current_account.id, account_approve_id: current_account.id)
      NotifyService.new.call(@music.account, :rejected_music, @music)
    else
      raise Mastodon::NotPermittedError
    end
    render json: @music, serializer: REST::Music::MusicSerializer
  end

  private

  def set_music
    @music = Music.find_by!(id: params[:id])
  end

  def load_musics
    @music = Music.reorder(id: :desc)
    @music = @music.reorder(created_at: :desc) if params[:sort_by] == 'lastest'
    @music = @music.reorder(created_at: :asc) if params[:sort_by] == 'oldest'
    @music = @music.merge(Music.where(status: params[:status])) if params[:status]
    @music = @music.merge(Music.where(account_approve_id: params[:account_approve_id])) if params[:account_approve_id]
    @music = @music.merge(Music.where(id: params[:music_id])) if params[:music_id]
    @music = @music.merge(Music.where(page_owner_id: params[:page_owner_id])) if params[:page_owner_id]
    @music = @music.merge(Music.search_by_name(params[:name])) if params[:name].present?
    @music
  end

  def check_rejected_reason
    if params[:status] == 'rejected' && params[:note].nil?
      render json: { message: 'error', error: true, reason: "Lý do từ chối không được để trống." }, status: 422
    end
  end

end
