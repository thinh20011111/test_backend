# frozen_string_literal: true

class Api::V1::AlbumsController < Api::BaseController
  include Authorization
  before_action -> { doorkeeper_authorize! :read, :'read:lists' }
  before_action :require_user!
  before_action :set_album, only: [:update, :destroy, :media_attachments, :show]

  def media_attachments
    authorize @album, :show?
    @media_attachments = load_media_attachments
    render json: @media_attachments, each_serializer: REST::MediaAttachmentSerializer, relationships: status
  end

  def show
    authorize @album, :show?
    render json: @album, serializer: REST::DetailAlbumSerializer,
    page_relationships: PageRelationshipsPresenter.new([@album.page_id].compact, current_account.id),
    group_relationships: GroupRelationshipsPresenter.new([@album.group_id].compact, current_account.id)
  end

  def create
    if params[:media_ids].count > 1000
      raise Mastodon::ValidationError, 'Album chỉ có thể tải tối đa 1000 ảnh.'
    end
    if params[:media_ids]
      @media_attachments = MediaAttachment.where(id: params[:media_ids]).where(album_id: nil)
    end
    @album = Album.create!(album_params.merge(media_attachments: @media_attachments, account: current_account))
    create_status
    render json: @album, serializer: REST::AlbumSerializer
  end

  def update
    authorize @album, :update?
    if params[:media_ids].present? && ( params[:media_ids].count > 1000 || @album.media_count > 1000 || (@album.media_count + params[:media_ids].count) > 1000 )
      raise Mastodon::ValidationError, 'Album chỉ có thể tải tối đa 1000 ảnh.'
    end
    @album.update!(album_params)
    if params[:media_ids]
      MediaAttachment.where(id: params[:media_ids]).where(album_id: nil).update(album_id: @album[:id])
    end
    create_status
    if @album.previous_changes[:visibility].present?
      UpdateVisibilityAlbumWorker.perform_async(@album[:id])
    end
    render json: @album, serializer: REST::AlbumSerializer
  end

  def destroy
    authorize @album, :update?
    RemovalAlbumWorker.perform_async(@album[:id])
    @album.destroy!
    render_empty_success
  end

  private

  def media_type_scope
    if params[:media_type] == 'video'
      MediaAttachment.video_type
    elsif params[:media_type] == 'image'
      MediaAttachment.image_type
    end
  end

  def load_media_attachments
    @media_attachments = MediaAttachment.where(album_id: @album[:id]).where.not(status_media_id: nil).reorder(id: :desc)
    @media_attachments.merge!(media_type_scope) if params[:media_type].present?
    @media_attachments = @media_attachments.includes(:status, status_media: [:status_stat])
    if current_account.friends?(@album.account_id)
      @media_attachments.merge!(MediaAttachment.where(status: { visibility: [:public, :friend] }))
    elsif current_account.id != @album.account_id
      @media_attachments.merge!(MediaAttachment.where(status: { visibility: [:public] }))
    end
    @media_attachments.paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id]
    )
  end

  def create_status
    if params[:media_ids]
      PostStatusService.new.call(
        current_user.account,
        text: '',
        media_ids: params[:media_ids],
        visibility: params[:visibility],
        with_rate_limit: true,
        album_id: @album[:id],
        page_id: album_params[:page_id],
        group_id: album_params[:group_id],
      )
      @album&.increment!('statuses_count')
      @album&.increment!('media_count', params[:media_ids].length())
    end
  end

  def set_album
    @album = Album.find(params[:id])
  end

  def album_params
    params.permit(:title, :description, :visibility, :page_id, :group_id)
  end
end
