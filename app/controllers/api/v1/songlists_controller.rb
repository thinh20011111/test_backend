# frozen_string_literal: true

class Api::V1::SonglistsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }
  before_action :require_user!
  before_action :set_songlist, only: [:show, :update, :destroy, :add_music, :remove_music, :musics]

  def index
    @songlists = current_account.songlists.page(params[:page]).per(limit_param(20)).reorder(created_at: :desc)
    @songlists = cache_collection(@songlists, Songlist, [:account, :banner])
    render json: @songlists, each_serializer: REST::Music::SonglistSerializer
  end

  def show
    render json: @songlist, serializer: REST::Music::SonglistSerializer
  end
 
  def musics
    @musics = load_musics
    @songlists = cache_collection(load_musics, SonglistMusic, [music: [:account, :account_approve, :banner, :media]])
    render json: @musics, each_serializer: REST::Music::SonglistMusicSerializer
  end

  def create
    @songlist = Songlist.create!(songlist_params.merge(account: current_account))
    render json: @songlist, serializer: REST::Music::SonglistSerializer
  end

  def update
    @songlist.update!(songlist_params)
    render json: @songlist, serializer: REST::Music::SonglistSerializer
  end

  def remove_music
    @songlist_music = @songlist.songlist_musics.where(id: params[:songlist_music_id]).first
    @songlist_music&.destroy!
    render_empty_success
  end

  def add_music
    @musics = Music.where(id: params[:music_ids])
    if @musics.where(status: ['pending', 'rejected']).exists?
      raise Mastodon::ValidationError, 'Có bài hát không hợp lệ trong danh sách'
    end
    data = @musics.map do |music|
      { music: music }
    end
   
    @songlist.songlist_musics.create(data)
    render_empty_success
  end

  def destroy
    @songlist.destroy!
    render_empty_success
  end

  private

  def songlist_params
    params.permit(:name, :banner_id)
  end

  def set_songlist
    @songlist = Songlist.find_by!(id: params[:id])
  end

  def load_musics
    scope = @songlist.songlist_musics.order(position: :desc, created_at: :desc)
    scope.page(params[:page]).per(limit_param(20))
  end
end
