# frozen_string_literal: true

class Api::V1::MusicHistoriesController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }
  before_action :require_user!

  def index
    @music_histories = Music.where(id: MusicHistory.where(account: current_account).distinct(:music_id).pluck(:music_id)).take(10)
    render json: @music_histories, each_serializer: REST::Music::MusicSerializer,
           page_relationships: PageRelationshipsPresenter.new(@music_histories.pluck(:page_owner_id), current_user&.account_id)
  end

  def album_histories
    album_histories = Playlist.where(id: PlaylistHistory.where(account: current_account).pluck(:playlist_id)).take(10)
    render json: album_histories, each_serializer: REST::Music::PlaylistSerializer
  end

  def create
    music = Music.find(music_params[:music_id])
    authorize music, :show?
    if music.status == 'approved'
      duration =  music&.media.file_meta['original']['duration'].round
      music_history = MusicHistory.where(account_id: current_account.id, music_id: music_params[:music_id])
                                  .where('created_at > ?', duration.seconds.ago)
                                  .first_or_initialize
      if music_history.persisted?
        if truthy_param?(:view_30s) && music_history.created_at == music_history.updated_at
          music&.increment!(:views_count)
          music_history.update!(updated_at: Time.zone.now)
        end
      else
        music_history.save
      end
    end
    render_empty_success
  end

  private

  def music_params
    params.permit(:music_id)
  end
end
