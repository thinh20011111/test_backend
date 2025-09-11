# frozen_string_literal: true

class Api::V1::MusicsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }
  before_action :require_user!
  before_action :set_music, only: [:show, :update, :destroy]

  def index
    limit = params[:limit].present? ? params[:limit].to_i : DEFAULT_STATUSES_LIMIT
    offset = params[:offset].present? ? params[:offset].to_i : 0
    @musics = cache_collection(cache_music.offset(offset).limit(limit), Music, [:account, :account_approve, :banner, :media, [page_owner: [:page_categories, :banner]]])

    render json: @musics, each_serializer: REST::Music::MusicSerializer
  end

  def top_musics
    music_query = Music.joins(:account).where(status: :approved, approval_time: 1.month.ago..Time.now.utc)
                       .where(account: { suspended_at: nil })
                       .where.not(page_owner_id: current_account.excluded_from_timeline_page_ids).order(views_count: :desc)
    @musics = cache_collection(music_query, Music, [:account, :account_approve, :banner, :playlists, :media, [page_owner: [:page_categories, :banner]]])

    render json: @musics, each_serializer: REST::Music::MusicSerializer,
           page_relationships: PageRelationshipsPresenter.new(@musics.pluck(:page_owner_id), current_account.id)
    # render json: {
    #   musics: ActiveModel::Serializer::CollectionSerializer.new(
    #     @musics,
    #     serializer: REST::Music::MusicSerializer,
    #     page_relationships: PageRelationshipsPresenter.new(@musics.pluck(:page_owner_id), current_user&.account_id),
    #     total_accounts: total_accounts
    #   ),
    #  charts: [],
    # }
  end

  def latest_musics
    music_query = Music.where(status: :approved).order('approval_time DESC NULLS LAST')
                       .where.not(page_owner_id: current_account.excluded_from_timeline_page_ids)
    music_query = music_query.merge(Music.where(music_category_id: params[:music_category_id])) if params[:music_category_id]

    @musics = cache_collection(music_query.page(params[:page]).per(limit_param(20)), Music)
    render json: @musics, each_serializer: REST::Music::MusicSerializer,
           page_relationships: PageRelationshipsPresenter.new(@musics.pluck(:page_owner_id), current_account.id)
  end

  def chart
    music_histories = MusicHistory.select('music_id, COUNT(account_id) AS total_accounts')
                                  .where(created_at: 1.day.ago..Time.now.utc, music_id: Music.where(status: :approved).where.not(page_owner_id: current_account.excluded_from_timeline_page_ids).select(:id))
                                  .group(:music_id)
                                  .order('total_accounts DESC')
                                  .limit(limit_param(20))
    total_accounts = {}
    music_histories.each do |history|
      total_accounts[history.music_id] = history.total_accounts
    end
    @musics = cache_collection(Music.where(id: music_histories.to_a.pluck(:music_id)).order_by_ids(music_histories.pluck(:music_id), Music), Music, [:account, :account_approve, :banner, :playlists, :media, [page_owner: [:page_categories, :banner]]])

    data = charts(@musics.take(3))
    render json: {
      musics: ActiveModel::Serializer::CollectionSerializer.new(
        @musics,
        serializer: REST::Music::MusicSerializer,
        page_relationships: PageRelationshipsPresenter.new(@musics.pluck(:page_owner_id), current_user&.account_id),
        total_accounts: total_accounts
      ),
      charts: data,
    }
  end

  def list_by_categories
    music_category = MusicCategory.where(code: params[:code]).first

    @musics = []
    unless music_category.nil?
      start_of_week = Time.current.beginning_of_week
      @musics = Music
                .left_joins(:music_histories)
                .where(music_category_id: music_category.id, status: :approved)
                .where.not(page_owner_id: current_account.excluded_from_timeline_page_ids)
                .where('music_histories.created_at >= ?', start_of_week)
                .select('musics.*, COUNT(music_histories.id) AS weekly_views')
                .group('musics.id')
                .order('weekly_views DESC, approval_time DESC NULLS LAST')
                .page(params[:page])
                .per(limit_param(20))
      @musics = @musics.order(views_count: :desc).page(params[:page]).per(limit_param(20))
    end

    @musics = cache_collection(@musics, Music, [:account, :account_approve, :banner, :media, [page_owner: [:page_categories, :banner]]])
    render json: @musics, each_serializer: REST::Music::MusicSerializer,
           page_relationships: PageRelationshipsPresenter.new(@musics.pluck(:page_owner_id), current_user&.account_id)
  end

  def cache_music
    scope = Music.where(account: current_account)
    scope = scope.merge(Music.search_by_title(params[:keyword])) if params[:keyword]
    scope
  end

  def show
    authorize @music, :show?
    render json: @music, serializer: REST::Music::MusicSerializer,
           page_relationships: PageRelationshipsPresenter.new([@music.page_owner_id], current_user&.account_id)
  end

  def create
    status = if current_account.user.moderator? || current_account.user.admin?
               :approved
             else
               :pending
             end
    media = MediaAttachment.find_by!(id: music_params[:media_id])
    unless media.type == 'audio'
      raise Mastodon::ValidationError, 'Định dạng file không hợp lệ'
    end
    copyright = MediaAttachment.find_by!(id: music_params[:copyright_id])
    unless %w(image document).include?(copyright.type)
      raise Mastodon::ValidationError, 'File bản quyền phải là ảnh hoặc PDF'
    end

    duration = media.file.meta['original']['duration']
    bitrate = media.file.meta['original']['bitrate']
    size = media.file.size
    if duration < 1 || duration > 3600
      raise Mastodon::ValidationError, 'Thời lượng bài hát tối thiểu là 1 giây và tối đa là 60 phút'
    end
    if bitrate < 128_000
      raise Mastodon::ValidationError, 'Chất lượng bài hát tối thiểu là 128kbps'
    end
    if size > 60 * 1024 * 1024
      raise Mastodon::ValidationError, 'Dung lượng bài hát tối đa là 60Mb'
    end

    @music = Music.create!(music_params.merge(account: current_account, status: status))
    MusicHistory.create!(account_id: current_account.id, music: @music)
    copyright.update(attachment_linked: true)
    params[:music_author_added]&.each do |target_account_id|
      @invitation = MusicInvitationAuthor.where(music: @music, page_owner_id: params[:page_owner_id], account: current_account, status: :pending, target_account_id: target_account_id).first_or_initialize
      unless @invitation.persisted?
        if target_account_id.to_s == current_account.id.to_s
          @invitation.status = :approved
          @invitation.save
        else
          @invitation.save
          NotifyService.new.call(@invitation.target_account, :music_invitation_author, @invitation)
        end

      end
    end
    render json: @music, serializer: REST::Music::MusicSerializer
  end

  def update
    authorize @music, :update?
    @music.update!(music_update_params)
    params[:music_host_added]&.each do |target_account_id|
      @invitation = MusicInvitationAuthor.where(music: @music, account: current_account, status: :pending, target_account_id: target_account_id).first_or_initialize
      unless @invitation.persisted?
        if target_account_id == current_account.id
          @invitation.status = :approved
          @invitation.save
        else
          @invitation.save
          NotifyService.new.call(@invitation.target_account, :music_invitation_author, @invitation)
        end
      end
    end

    params[:music_host_removed]&.each do |target_account_id|
      MusicInvitationAuthor.where(music: @music, page_owner_id: @music.page_owner_id, account: current_account, target_account_id: target_account_id).destroy_all
      MusicAuthor.where(music: @music, account_id: target_account_id).destroy_all
    end

    render json: @music, serializer: REST::Music::MusicSerializer
  end

  def destroy
    authorize @music, :destroy?
    @music.destroy!
    render_empty_success
  end

  def uploaded_songs
    music_query = Music.where(page_owner_id: PageAccount.where(account_id: current_account.id, role: [:admin, :moderator, :owner]).select(:page_id)).order(id: :desc)
    music_query = music_query.where(page_owner_id: params[:page_id], status: 'approved') if params[:page_id].present?
    music_query = music_query.merge(Music.search_by_name(params[:q])) if params[:q]
    music_query = music_query.merge(Music.where(status: params[:status])) if params[:status]
    music_query = music_query.merge(Music.where(music_category_id: params[:music_category_id])) if params[:music_category_id]
    if params[:exclude_playlist_id].present?
      @playlist = Playlist.find_by!(id: params[:exclude_playlist_id])
      music_query = music_query.merge(Music.where.not(id: @playlist.musics.select(:id)).where(page_owner_id: @playlist.page_owner_id))
    end
    @uploaded_songs = music_query.page(params[:page]).per(limit_param(20))
    @uploaded_songs = cache_collection(@uploaded_songs, Music, [:account, :account_approve, :banner, :media, :playlists, :report_violation, :complain, [page_owner: [:page_categories, :banner]]])
    render json: @uploaded_songs, each_serializer: REST::Music::MusicSerializer
  end

  def list_uploaded_songs
    music_query = Music.where(account: current_account)
    music_query = music_query.where(page_owner_id: params[:page_id], status: 'approved') if params[:page_id].present?
    music_query = music_query.merge(Music.search_by_name(params[:q])) if params[:q]
    music_query = music_query.merge(Music.where(status: params[:status])) if params[:status]
    if params[:exclude_playlist_id].present?
      @playlist = Playlist.find_by!(id: params[:exclude_playlist_id])
      music_query = music_query.merge(Music.where.not(id: @playlist.musics.select(:id)).where(page_owner_id: @playlist.page_owner_id))
    end
    count = music_query.count
    @uploaded_songs = music_query.page(params[:page]).per(limit_param(20))
    @uploaded_songs = cache_collection(@uploaded_songs, Music, [:account, :account_approve, :banner, :media, [page_owner: [:page_categories, :banner]]])
    render json: @uploaded_songs, adapter: :json, each_serializer: REST::Music::MusicSerializer,
           root: 'data', meta: { total: count }
  end

  def destroy_uploaded_songs
    destroy_musics = params[:music_ids]
    @music = Music.where(id: destroy_musics).first
    authorize @music, :destroy_uploaded_songs?
    if @music && @music.status == 'approved'
      render json: { message: 'Bài hát tải lên đã được duyệt không thể xoá. ' }
    elsif @music
      @music.destroy!
      Notification.where(activity: @music).delete_all
      render_empty_success
    else
      render json: { error: 'Record not found' }, status: 404
    end
  end

  def music_author_list
    @musics = if params[:account_id].present?
                author = Account.find_by!(id: params[:account_id])
                Music.where(id: MusicAuthor.where(account_id: author.id).select(:music_id), status: 'approved')
              else
                Music.where(id: MusicAuthor.where(account_id: current_account.id).select(:music_id))
              end
    @musics = @musics.where.not(page_owner_id: current_account.excluded_from_timeline_page_ids)
    count = @musics.count
    @musics = @musics.page(params[:page]).per(limit_param(20))
    @musics = cache_collection(@musics, Music, [:account, :banner, :media, [page_owner: [:page_categories, :banner, :avatar_media]]])
    render json: @musics, adapter: :json, each_serializer: REST::Lightweight::MusicSerializer,
           root: 'data', meta: { total: count }
  end

  private

  def music_params
    params.permit(:name, :banner_id, :media_id, :page_owner_id, :music_category_id, :description, :copyright_id)
  end

  def music_update_params
    params.permit(:name, :media_id, :music_category_id)
  end

  def set_music
    @music = Music.find_by!(id: params[:id])
  end

  def charts(musics)
    current_hour = (Time.now.utc.hour + 7) % 24
    listenings_data = MusicHistory.where(music_id: musics.take(3).pluck(:id), updated_at: 1.year.ago..Time.now.utc, created_at: 1.day.ago..Time.now.utc)
                                  .group(:music_id, 'EXTRACT(HOUR FROM created_at)')
                                  .select('music_id, EXTRACT(HOUR FROM created_at) + 7 as hour, COUNT(account_id) as listen_count')
                                  .order(Arel.sql("CASE WHEN EXTRACT(HOUR FROM created_at) >= #{current_hour} THEN EXTRACT(HOUR FROM created_at) - #{current_hour} ELSE EXTRACT(HOUR FROM created_at) - #{current_hour} END"))

    grouped_data = listenings_data.group_by { |entry| entry['music_id'] }
    data = []
    page_relationships = PageRelationshipsPresenter.new(@musics.pluck(:page_owner_id), current_user&.account_id)
    musics.take(3).each do |music|
      grouped_hours = grouped_data[music.id]&.group_by { |entry| Integer(entry['hour']).to_s } || []
      hours = []
      23.times do |index|
        key = current_hour - 22 + index
        key += 24 if key.negative?
        key_str = key.to_s
        value = if grouped_hours[key_str].nil?
                  0
                else
                  grouped_hours[key_str][0].listen_count
                end

        hours.push({ key: key, value: value })
      end
      data.push({
                  music: ActiveModelSerializers::SerializableResource.new(music, serializer: REST::Music::MusicSerializer, page_relationships: page_relationships),
        hours: hours,
                })
    end
    data
  end
end
