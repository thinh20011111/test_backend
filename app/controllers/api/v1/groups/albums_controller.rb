# frozen_string_literal: true

class Api::V1::Groups::AlbumsController < Api::BaseController
  include Authorization
  before_action -> { doorkeeper_authorize! :read, :'read:lists' }
  before_action :require_user!
  before_action :set_group
  before_action :set_album, only: [:update, :destroy, :media_attachments]

  def index
    authorize @group, :is_member? if @group.is_private
    @lists = load_album
    render json: @lists, each_serializer: REST::AlbumSerializer
  end

  private

  def media_type_scope
    if params[:media_type] == 'video'
      MediaAttachment.video_type
    elsif params[:media_type] == 'image'
      MediaAttachment.image_type
    end
  end

  def set_group
    @group = Group.find(params[:group_id])
  end

  def load_album
    @group.albums.includes(media_attachment: [:frame]).reorder(category: :desc, created_at: :desc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :id
    )
  end

  def set_album
    @album = Album.find(params[:id])
  end
end
