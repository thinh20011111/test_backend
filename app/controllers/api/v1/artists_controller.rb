# frozen_string_literal: true

class Api::V1::ArtistsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :set_artist, only: [:musics, :albums, :fans]

  def index
    pages = Page.joins(:musics)
                .where(musics: { status: :approved })
                .group('pages.id')
                .order('MAX(musics.updated_at) desc')
                .where.not(id: current_account.excluded_from_timeline_page_ids)
                .page(params[:page])
                .per(limit_param(10))
    pages = cache_collection(pages, Page, [:avatar_media, :page_categories, :banner])
    render json: pages, each_serializer: REST::Lightweight::PageSerializer
  end

  def fans
    pages = Page.includes(:musics).where(musics: { status: :approved })
                .where.not(id: @artist.id)
                .order('musics.updated_at desc').page(params[:page]).per(limit_param(10))
    render json: pages, each_serializer: REST::Lightweight::PageSerializer
  end

  def musics
    @musics = cache_collection(@artist.musics
                                .where(status: :approved)
                                .order(views_count: :desc)
                                .page(params[:page])
                                .per(limit_param(10)), Music)

    render json: @musics, each_serializer: REST::Music::MusicSerializer,
           page_relationships: PageRelationshipsPresenter.new(@musics.pluck(:page_owner_id), current_user&.account_id)
  end

  def albums
    @albums = cache_collection(@artist.playlists
                                  .where(status: :approved)
                                  .order(views_count: :desc)
                                  .page(params[:page])
                                  .per(limit_param(10)), Playlist)

    render json: @albums, each_serializer: REST::Music::PlaylistSerializer
  end

  private

  def set_artist
    @artist = Page.find(params[:id])
  end
end
