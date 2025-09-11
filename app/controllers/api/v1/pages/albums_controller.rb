# frozen_string_literal: true

class Api::V1::Pages::AlbumsController < Api::BaseController
  include Authorization
  before_action -> { doorkeeper_authorize! :read, :'read:lists' }
  before_action :require_user!
  before_action :set_page

  def index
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

  def set_page
    @page = Page.find(params[:page_id])
  end

  def load_album
    @page.albums.includes(media_attachment: [:frame]).reorder(category: :desc, created_at: :desc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :id
    )
  end
end
