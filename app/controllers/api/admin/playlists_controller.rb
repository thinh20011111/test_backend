class Api::Admin::PlaylistsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }
  before_action :require_user!
  before_action :set_playlist, only: [:show, :update]
  before_action :check_rejected_reason, only: [:update]
  before_action :check_staff!, only: [:create]

  def index
    @playlist = load_playlists.page(params[:page]).per(limit_param(20))
    @playlist = cache_collection(@playlist, Playlist)
    render json: @playlist, adapter: :json, each_serializer: REST::Admin::PlaylistSerializer,
           root: 'data', meta: { total: load_playlists.count }
  end

  def show
    render json: @playlist, serializer: REST::Admin::PlaylistSerializer
  end

  def create
    @playlist = Playlist.create(playlist_params.merge(account: current_account, status: :approved, created_by_admin: true))
    PlaylistHistory.create!(account_id: current_account.id, playlist: @playlist)

    playlist_music_ids = params[:playlist_music_ids]

    if playlist_music_ids.present?
      playlist_musics = Music.where(id: playlist_music_ids)

      playlist_music_params = playlist_musics.map { |pm| { music: pm } }
      @playlist.playlist_musics.create(playlist_music_params)
    end

    render json: @playlist, serializer: REST::Admin::PlaylistSerializer
  end

  def update
    if @playlist.status == 'pending' && params[:status] == 'approved'
      @playlist.update!(status: :approved, note: params[:note], from_account_id: current_account.id, account_approve_id: current_account.id, updated_at: Time.now.utc)
      NotifyService.new.call(@playlist.account, :approved_playlist, @playlist)
      Chewy.strategy.current.update(PlaylistsIndex, [@playlist.id])
    elsif @playlist.status == 'pending' && params[:status] == 'rejected'
      @playlist.update!(status: :rejected, note: params[:note], from_account_id: current_account.id, account_approve_id: current_account.id, updated_at: Time.now.utc)
      NotifyService.new.call(@playlist.account, :rejected_playlist, @playlist)
    else
      raise Mastodon::NotPermittedError
    end
    render json: @playlist, serializer: REST::Admin::PlaylistSerializer
  end

  private

  def playlist_params
    params.permit(:name, :banner_id, :description, :page_owner_id, :music_category_id)
  end

  def set_playlist
    @playlist = Playlist.find_by!(id: params[:id])
  end

  def load_playlists
    @playlist = Playlist.reorder(id: :desc)
    @playlist = @playlist.reorder(created_at: :desc) if params[:sort_by] == 'lastest'
    @playlist = @playlist.reorder(created_at: :asc) if params[:sort_by] == 'oldest'
    @playlist = @playlist.merge(Playlist.where(status: params[:status])) if params[:status]
    @playlist = @playlist.merge(Playlist.where(account_approve_id: params[:account_approve_id])) if params[:account_approve_id]
    @playlist = @playlist.merge(Playlist.where(id: params[:playlist_id])) if params[:playlist_id]
    @playlist = @playlist.merge(Playlist.where(page_owner_id: params[:page_owner_id])) if params[:page_owner_id]
    @playlist = @playlist.merge(Playlist.where(music_category_id: params[:music_category_id])) if params[:music_category_id]
    @playlist = @playlist.merge(Playlist.search_by_name(params[:name])) if params[:name].present?
    @playlist = @playlist.merge(Playlist.where(created_by_admin: params[:created_by_admin])) if params[:created_by_admin]
    @playlist
  end

  def check_rejected_reason
    if params[:status] == 'rejected' && params[:note].nil?
      render json: { message: 'error', error: true, reason: 'Lý do từ chối không được để trống.' }, status: 422
    end
  end
end
