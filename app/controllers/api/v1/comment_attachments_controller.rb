# frozen_string_literal: true

class Api::V1::CommentAttachmentsController < Api::BaseController
  include Authorization
  before_action -> { doorkeeper_authorize! :write, :'write:media' }
  before_action :require_user!, except: [:create]
  before_action :set_comment_attachment, except: [:create, :sync_media]
  before_action :check_processing, except: [:create, :sync_media]

  def create
    @comment_attachment = current_account.comment_attachments.create!(comment_attachment_params)
    render json: @comment_attachment, serializer: REST::Lightweight::CommentAttachmentSerializer
  rescue Paperclip::Errors::NotIdentifiedByImageMagickError
    render json: file_type_error, status: 422
  rescue Paperclip::Error
    render json: processing_error, status: 500
  end

  def sync_media
    @comment_attachment = CommentAttachment.where(account: current_account, video_id: sync_params[:video_id]).first
    if @comment_attachment.nil?
      media_params = sync_params.merge(account: current_account)
      media_params[:remote_url] = :pending if media_params[:remote_url].nil?

      @comment_attachment = CommentAttachment.create!(media_params.merge(type: :video, file_meta: { original: { duration: params[:duration] } }))
    elsif params[:resolution] && params[:resolution] <= 360
      @comment_attachment.update!(sync_params)
      unless @comment_attachment.comment_id.nil?
        check_media = CommentAttachment.where(comment_id: @comment_attachment.comment_id, remote_url: :pending).where.not(video_id: nil).first
        if check_media.nil?
          @comment_attachment.comment.update!(processing: :done)
          # @comment = @comment_attachment.comment
          CommentClassificationWorker.perform_async(@comment_attachment.comment_id)
        end
      end
    end
    render json: @comment_attachment, serializer: REST::Lightweight::CommentAttachmentSerializer
  end

  private

  def set_comment_attachment
    @comment_attachment = MediaAttachment.find(params[:id])
  end

  def check_processing
    render json: processing_error, status: 422 if @comment_attachment.processing_failed?
  end

  def comment_attachment_params
    params.permit(:file, :thumbnail, :overlay, :description, :focus, :frame_id, :show_url, :sound_id)
  end

  def sync_params
    params.permit(:remote_url, :thumbnail_remote_url, :video_id, :description, :low_quality_video)
  end

  def file_type_error
    { error: 'File type of uploaded media could not be verified' }
  end

  def processing_error
    { error: 'Không thể tải file của bạn! Kích thước ảnh không phù hợp' }
  end
end
