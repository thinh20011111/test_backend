# frozen_string_literal: true

class REST::MediaAttachmentSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :type, :url, :preview_url,
             :remote_url, :low_quality_url, :preview_remote_url, :text_url, :meta,
             :description, :position, :blurhash, :status_id, :show_url, :created_at
  attribute :post_type, if: :moment?
  belongs_to :frame, serializer: REST::FrameSerializer
  belongs_to :sound, serializer: REST::Lightweight::SoundSerializer
  belongs_to :status_media, serializer: REST::Lightweight::StatusMediaSerializer
  def id
    object.id.to_s
  end

  def status_id
    object.status_id.to_s
  end

  def url
    if object.not_processed?
      nil
    elsif object.needs_redownload?
      media_proxy_url(object.id, :original)
    else
      full_asset_url(object.file.url(:original))
    end
  end

  def remote_url
    if !object.video_id.nil? && object.remote_url != 'pending'
      ENV['PEERTUBE_PUBLIC'] + ENV['PEERTUBE_FOLDER_VIDEO'] + object.video_id + '/' + object.remote_url
    else
      object.remote_url.presence
    end
  end

  def low_quality_url
    if !object.video_id.nil? && !object.low_quality_video.nil?
      ENV['PEERTUBE_PUBLIC'] + ENV['PEERTUBE_FOLDER_VIDEO'] + object.video_id + '/' + object.low_quality_video
    else
      object.low_quality_video.presence
    end
  end

  def preview_url
    if remote_url.nil?
      if object.needs_redownload?
        media_proxy_url(object.id, :small)
      elsif object.thumbnail.present?

        full_asset_url(object.thumbnail.url(:original))
      elsif object.file.styles.key?(:small)
        full_asset_url(object.file.url(:small))
      end
    else
      preview_remote_url
    end
  end

  def preview_remote_url
    if !object.video_id.nil? && !object.thumbnail_remote_url.nil?
      ENV['PEERTUBE_PUBLIC'] + ENV['PEERTUBE_FOLDER_PREVIEW'] + object.thumbnail_remote_url
    else
      object.thumbnail_remote_url || object.thumbnail_remote_url
    end
  end

  def text_url
    object.local? && object.shortcode.present? ? medium_url(object) : nil
  end

  def meta
    object.file.meta
  end

  def description
    if object.status_media&.text?
      object.status_media.text
    else
      object.description
    end
  end

  def post_type
    object.status_media.post_type
  end

  def moment?
    object.status_media&.post_type == 'moment'
  end
end
