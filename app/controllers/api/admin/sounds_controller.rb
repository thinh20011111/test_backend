# frozen_string_literal: true

class Api::Admin::SoundsController < Api::BaseController
  include Authorization
  include RoutingHelper
  
  before_action :require_user!
  before_action :check_staff!
  before_action :set_sound, only: [:show]
  before_action :set_media, only: [:create]

  def index
    @sound = load_sound.page(params[:page]).per(limit_param(20))
    render json: @sound, adapter: :json, each_serializer: REST::Sound::SoundSerializer,
                 root: 'data', meta: { total: load_sound.count }
  end
  
  def show
    render json: @sound, serializer: REST::Sound::SoundSerializer
  end
  
  def create
    @sound = Sound.create(sound_params.merge(account_id: current_account.id))
    render json: @sound, serializer: REST::Sound::SoundSerializer
  end
  
  def approval_sounds
    sounds = Sound.where(id: params[:sound_id])
    if sounds.where(status: 'approved').exists?
      raise Mastodon::ValidationError, 'Bài hát đã được phê duyệt'
    end
    if params[:status] == 'approved'
      sounds.update_all(status: :approved, account_approve_id: current_account.id, updated_at: Time.zone.now)
    elsif params[:status] == 'rejected'
      sounds.update_all(status: :rejected, account_approve_id: current_account.id, updated_at: Time.zone.now)
    end
    render_empty_success
  end

  private

  def sound_params
    params.permit(:name, :media_id, :author, :banner_id)
  end

  def set_media
    if params[:media_id]
      media = MediaAttachment.find_by!(account: current_account, id: params[:media_id])
      media.update(attachment_linked: true)
      media.id
    end

    if params[:banner_id]
      banner = MediaAttachment.find_by!(account: current_account, id: params[:banner_id])
      banner.update(attachment_linked: true)
      banner.id
    end
  end

  def set_sound
    @sound = Sound.find(params[:id])
  end

  def load_sound
    @sound = Sound.all.reorder(id: :desc)
    @sound = @sound.reorder(created_at: :desc) if params[:sort_by] == 'lastest'
    @sound = @sound.reorder(created_at: :asc) if params[:sort_by] == 'oldest'
    @sound = @sound.merge(Sound.where(status: params[:status])) if params[:status]
    @sound = @sound.merge(Sound.where(account_approve_id: params[:account_approve_id])) if params[:account_approve_id]
    @sound = @sound.merge(Sound.where(account_id: params[:account_id])) if params[:account_id]
    @sound = @sound.merge(Sound.search_by_name(params[:name])) if params[:name].present?
    @sound = @sound.merge(Sound.search_by_author(params[:author])) if params[:author].present?
    @sound
  end
end
