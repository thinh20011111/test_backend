# frozen_string_literal: true

class Api::V1::MusicCategoriesController < Api::BaseController
  before_action :require_user!
  before_action :set_music_category, except: [:index]

  def index
    @lists = MusicCategory.where(parent_category_id: nil).order(:id)
    render json: @lists, each_serializer: REST::Music::MusicCategorySerializer
  end

  def show
    @lists = MusicCategory.includes(children: {playlists: [:banner]}).where(parent_category_id: @music_category.id)
    render json: @lists, each_serializer: REST::Music::MusicCategoryDetailSerializer
  end

  def albums
    load_playlists = Playlist.where(music_category_id: @music_category.id, status: "approved").order(views_count: :desc)
    @lists = load_playlists.page(params[:page]).per(limit_param(20))
    @lists = cache_collection(@lists, Playlist)
    render json: @lists, adapter: :json, each_serializer: REST::Music::PlaylistSerializer,
           root: 'data', meta: { total: load_playlists.count }
  end

  private

  def set_music_category
    @music_category = MusicCategory.find(params[:id])
  end

end
