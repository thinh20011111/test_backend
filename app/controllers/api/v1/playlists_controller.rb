# frozen_string_literal: true

class Api::V1::PlaylistsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }
  before_action :require_user!
  before_action :set_playlist, only: [:show, :update, :destroy, :add_music, :remove_music, :musics]
  def index
    @playlists = Playlist.where(page_owner_id: PageAccount.where(account: current_account, role: [:moderator, :admin, :owner]).select(:page_id))
                         .where.not(page_owner_id: current_account.excluded_from_timeline_page_ids)
                         .page(params[:page]).per(limit_param(20))

    @playlists = cache_collection(@playlists, Playlist, [:music_category, :account_approve, :banner, account: [avatar_media: [:frame]], page_owner: [:avatar_media, :page_categories, :banner]])
    render json: @playlists, each_serializer: REST::Music::PlaylistSerializer,
           page_relationships: PageRelationshipsPresenter.new(@playlists.pluck(:page_owner_id), current_user&.account_id)
  end

  def show
    authorize @playlist, :show?
    playlist_history = PlaylistHistory.where(account_id: current_account.id, playlist: @playlist).first_or_initialize
    if playlist_history.persisted?
      playlist_history.update!(updated_at: Time.now.utc)
    else
      playlist_history.save
    end
    render json: @playlist, serializer: REST::Music::PlaylistSerializer,
           page_relationships: PageRelationshipsPresenter.new([@playlist.page_owner_id], current_user&.account_id)
  end

  def top_albums
    playlist_histories = PlaylistHistory.select('playlist_id, COUNT(account_id) AS total_accounts')
                                        .where(updated_at: 7.days.ago..Time.now.utc, playlist_id: Playlist.where(status: :approved).pluck(:id))
                                        .group(:playlist_id)
                                        .order('total_accounts DESC')
                                        .where.not(playlist_id: Playlist.where(page_owner_id: current_account.excluded_from_timeline_page_ids).select(:id))
                                        .page(params[:page]).per(limit_param(20))
    @playlists = Playlist.where(id: playlist_histories.to_a.pluck(:playlist_id))
    @playlists = @playlists.reorder("#{params[:sort_by]} desc") if params[:sort_by].present?
    @playlists = cache_collection(@playlists, Playlist, [:music_category, :account, :account_approve, :banner, [page_owner: [:page_categories, :banner]]])
    render json: @playlists, each_serializer: REST::Music::PlaylistSerializer,
           page_relationships: PageRelationshipsPresenter.new(@playlists.pluck(:page_owner_id), current_user&.account_id)
  end

  def new_release_albums
    @playlists = Playlist.where(status: 'approved').where.not(page_owner_id: current_account.excluded_from_timeline_page_ids).order(id: :desc)
    @playlists = @playlists.merge(Playlist.where(music_category_id: params[:music_category_id])) if params[:music_category_id]

    @playlists = cache_collection(@playlists.page(params[:page]).per(limit_param(20)), Playlist, [:music_category, :account, :account_approve, :banner, [page_owner: [:page_categories, :banner]]])
    render json: @playlists, each_serializer: REST::Music::PlaylistSerializer
  end

  def created_albums
    @playlists = Playlist.where(page_owner_id: PageAccount.where(account_id: current_account.id, role: [:admin, :moderator, :owner]).select(:page_id)).where.not(page_owner_id: current_account.excluded_from_timeline_page_ids).order(id: :desc)
    @playlists = @playlists.page(params[:page]).per(limit_param(20))
    @playlists = cache_collection(@playlists, Playlist, [:music_category, :account, :account_approve, :banner, [page_owner: [:page_categories, :banner]]])
    render json: @playlists, each_serializer: REST::Music::PlaylistSerializer
  end

  def musics
    authorize @playlist, :show?
    @musics = cache_collection(load_musics, Music, [:account, :account_approve, :banner, :media, [page_owner: [:page_categories, :banner]]])
    render json: @musics, each_serializer: REST::Music::MusicSerializer,
           page_relationships: PageRelationshipsPresenter.new(@musics.pluck(:page_owner_id), current_user&.account_id)
  end

  def list_albums
    @playlists_admin = Playlist.where(created_by_admin: true, status: :approved)
                               .order(created_at: :desc)
                               .page(params[:page]).per(limit_param(20))

    @playlists_admin = cache_collection(@playlists_admin, Playlist, [:music_category, :account, :account_approve, :banner, [page_owner: [:page_categories, :banner]]])
    render json: @playlists_admin, each_serializer: REST::Music::PlaylistSerializer,
           page_relationships: PageRelationshipsPresenter.new(@playlists_admin.pluck(:page_owner_id), current_user&.account_id)
  end

  def create
    if params[:playlist_music_ids].blank?
      raise Mastodon::ValidationError, 'Bắt buộc thêm bài hát vào album'
    end
    @playlist = Playlist.create!(playlist_params.merge(account: current_account, status: :pending))
    PlaylistHistory.create!(account_id: current_account.id, playlist: @playlist)

    playlist_music_ids = params[:playlist_music_ids]

    if playlist_music_ids.present?
      playlist_musics = Music.where(id: playlist_music_ids)

      playlist_music_params = playlist_musics.map { |pm| { music: pm } }
      @playlist.playlist_musics.create(playlist_music_params)
    end

    render json: @playlist, serializer: REST::Music::PlaylistSerializer
  end

  def update
    authorize @playlist.page_owner, :page_admin?
    @playlist.update!(playlist_update_params.merge(status: 'pending'))
    playlist_music_ids = params[:playlist_music_ids]

    if playlist_music_ids.present?
      playlist_musics = Music.where(id: playlist_music_ids)

      playlist_music_params = playlist_musics.map { |pm| { music: pm } }
      @playlist.playlist_musics.create(playlist_music_params)
    end
    render json: @playlist, serializer: REST::Music::PlaylistSerializer
  end

  def remove_music
    @playlist = Playlist.find(params[:id])
    @page = Page.find_by(id: @playlist.page_owner_id)

    unless @playlist.account == current_account || current_account.user.admin? || PageAccount.where(account_id: current_account.id, page_id: @page.id, role: [:admin, :moderator, :owner]).exists?
      render json: { error: 'Chỉ admin, admin page hoặc chủ album mới có quyền xoá. ' }, status: :forbidden
      return
    end

    if @playlist
      @musics = @playlist.musics.find(params[:music_ids])
      @status_series = PlaylistMusic.where(music: @musics, playlist: @playlist)
      @status_series.destroy_all
      render_empty_success
    else
      render json: { error: 'Playlist not found' }, status: :not_found
    end
  end

  def add_music
    @musics = @playlist.page_owner.musics.where(id: params[:music_ids])
    if @musics.where(status: %w(pending rejected)).exists?
      raise Mastodon::ValidationError, 'Có bài hát không hợp lệ trong danh sách'
    end
    data = @musics.map do |music|
      { music: music }
    end
    @playlist.playlist_musics.create(data)
    render_empty_success
  end

  def destroy
    authorize @playlist, :destroy?
    @playlist.destroy!
    render_empty_success
  end

  private

  def playlist_params
    params.permit(:name, :banner_id, :description, :page_owner_id, :music_category_id)
  end

  def playlist_update_params
    params.permit(:name, :banner_id, :description, :music_category_id)
  end

  def set_playlist
    @playlist = Playlist.find_by!(id: params[:id])
  end

  def load_musics
    scope = @playlist.musics.order(created_at: :desc)
    if @playlist.page_owner && !@playlist.page_owner.page_accounts.where(account: current_account, role: [:admin, :moderator, :owner]).exists?
      scope = scope.where(status: :approved)
    end
    scope.page(params[:page]).per(limit_param(20))
  end
end
