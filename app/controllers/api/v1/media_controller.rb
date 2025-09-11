# frozen_string_literal: true

class Api::V1::MediaController < Api::BaseController
  include Authorization
  before_action -> { doorkeeper_authorize! :write, :'write:media' }, except: [:ended_livestream, :ending_livestream]
  before_action :require_user!, except: [:create, :ended_livestream, :ending_livestream]
  before_action :set_media_attachment, except: [:create, :sync_media, :ended_livestream, :ending_livestream]
  before_action :check_processing, except: [:create, :sync_media, :ended_livestream, :ending_livestream]

  def create
    @media_attachment = current_account.media_attachments.create!(media_attachment_params)
    render json: @media_attachment, serializer: REST::MediaAttachmentSerializer
  rescue Paperclip::Errors::NotIdentifiedByImageMagickError => e
    Rails.logger.error "ImageMagick identification error: #{e.message}"
    Rails.logger.error "File params: #{media_attachment_params.inspect}"
    render json: file_type_error, status: 422
  rescue ActiveRecord::RecordInvalid => e
    Rails.logger.error "Validation error: #{e.message}"
    Rails.logger.error "File params: #{media_attachment_params.inspect}"
    render json: { error: e.message }, status: 422
  rescue Paperclip::Error => e
    content_type = media_attachment_params[:file].content_type
    if content_type.start_with?('image/')
      render json: processing_error, status: 500
    elsif ['audio/mpeg', 'video/mp4'].include?(content_type)
      render json: processing_video_error, status: 422
    else
      render json: { error: 'Lỗi không xác định' }, status: 400
    end
  end

  def show
    @status_media = Status.find(@media_attachment[:status_media_id])
    @status = Status.find(@media_attachment[:status_id])
    authorize @status_media, :show?

    render json: @status_media, serializer: REST::StatusMediaSerializer,
           parent_status: @status,
           relationships: StatusRelationshipsPresenter.new([@status_media[:id]], current_user.account_id),
           status_relationships: StatusRelationshipsPresenter.new([@status_media[:id]], current_user.account_id),
           account_relationships: AccountRelationshipsPresenter.new([@status_media[:account_id]], current_user.account_id),
           group_relationships: GroupRelationshipsPresenter.new([@status_media[:shared_group_id], @status_media[:group_id]].compact, current_account.id),
           group_account_relationships: GroupAccountRelationshipsPresenter.new([@status_media[:account_id]].compact, @status_media[:group_id]),
           page_relationships: PageRelationshipsPresenter.new([@status_media[:page_id], @status_media[:page_owner_id], @status_media[:shared_page_id]].compact, current_user.account_id)
  end

  def update
    @media_attachment.update!(media_attachment_params)
    @media_attachment&.status_media&.update!(text: @media_attachment[:description])
    render json: @media_attachment, serializer: REST::MediaAttachmentSerializer, status: status_code_for_media_attachment
  end

  def destroy
    authorize @media_attachment, :destroy?
    @status = @media_attachment.status
    @check_media = MediaAttachment.where(status: @status, account: current_account).where.not(id: @media_attachment[:id]).first
    if @check_media.nil?
      @status.discard
      RemovalWorker.perform_async(@status.id, redraft: true)
      @status.account.statuses_count = @status.account.statuses_count - 1
    end
    @media_attachment.destroy!
    render_empty_success
  end

  def sync_media
    @media_attachment = MediaAttachment.where(account: current_account, video_id: sync_params[:video_id]).first
    if @media_attachment.nil?
      media_params = sync_params.merge(account: current_account)
      media_params[:remote_url] = :pending if media_params[:remote_url].nil?

      @media_attachment = MediaAttachment.create!(media_params.merge(type: :video, file_meta: { original: { duration: params[:duration] } }))
    elsif params[:resolution] && params[:resolution] <= 360
      @media_attachment.update!(sync_params)
      unless @media_attachment.status_id.nil?
        check_media = MediaAttachment.where(status_id: @media_attachment.status_id, remote_url: :pending).where.not(video_id: nil).first
        if check_media.nil?
          @media_attachment.status.update!(processing: :done)
          @status = @media_attachment.status
          # LocalNotificationWorker.perform_async(current_account.id, @status.id, @status.class.name, :created_status)
          LocalNotificationProducer.call({ receiver_account_id: current_account.id, activity_id: @status.id, activity_class_name: @status.class.name, type: :created_status })

          RedistributionWorker.perform_async(@media_attachment.status_id)
          #  Gửi sang hệ thống quản trị nội dung

        end
      end
    end
    render json: @media_attachment, serializer: REST::MediaAttachmentSerializer
  end

  def ended_livestream
    @media_attachment = MediaAttachment.where(video_id: sync_params[:video_id]).first!
    meta = @media_attachment.file_meta
    meta['original']['duration'] = params[:duration]
    @media_attachment.update!({ thumbnail_remote_url: params[:thumbnail_remote_url], file_meta: meta, remote_url: params[:remote_url] })
    # LocalNotificationWorker.perform_async(@media_attachment.account_id, @media_attachment.status_id, Status.name, :created_status)
    LocalNotificationProducer.call({ receiver_account_id: @media_attachment.account_id, activity_id: @media_attachment.status_id, activity_class_name: Status.name, type: :created_status })
    render_empty_success
  end

  def ending_livestream
    @media_attachment = MediaAttachment.where(video_id: sync_params[:video_id]).first!
    @media_attachment.status&.update(processing: :ended_live)
    render_empty_success
  end

  private

  def status_code_for_media_attachment
    @media_attachment.not_processed? ? 206 : 200
  end

  def set_media_attachment
    @media_attachment = MediaAttachment.find(params[:id])
  end

  def check_processing
    render json: processing_error, status: 422 if @media_attachment.processing_failed?
  end

  def media_attachment_params
    params.permit(:file, :thumbnail, :overlay, :description, :position, :focus, :frame_id, :show_url, :sound_id)
  end

  def sync_params
    params.permit(:remote_url, :thumbnail_remote_url, :video_id, :position, :description, :low_quality_video)
  end

  def file_type_error
    { error: 'File type of uploaded media could not be verified' }
  end

  def processing_error
    { error: 'Không thể tải file của bạn! Kích thước ảnh không phù hợp' }
  end

  def processing_video_error
    { error: 'File không đúng định dạng' }
  end
end
