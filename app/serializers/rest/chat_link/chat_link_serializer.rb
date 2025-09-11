# frozen_string_literal: true

class REST::ChatLink::ChatLinkSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :title, :image_url, :input_url

  def input_url
    instance_options[:input_url]
  end

  def url
    if object.banner.not_processed?
      nil
    elsif object.banner.needs_redownload?
      media_proxy_url(object.banner.id, :original)
    else
      full_asset_url(object.banner.file.url(:original))
    end
  end

  def remote_url(media_attachment)
    if !media_attachment.video_id.nil? && media_attachment.remote_url != 'pending'
      ENV['PEERTUBE_PUBLIC'] + ENV['PEERTUBE_FOLDER_VIDEO'] + media_attachment.video_id + '/' + media_attachment.remote_url
    else
      media_attachment.remote_url.presence
    end
  end

  def preview_url(media_attachment)
    if remote_url(media_attachment).nil?
      if media_attachment.needs_redownload?
        media_proxy_url(media_attachment.id, :small)
      elsif media_attachment.thumbnail.present?
        full_asset_url(media_attachment.thumbnail.url(:original))
      elsif media_attachment.file.styles.key?(:small)
        full_asset_url(media_attachment.file.url(:small))
      end
    else
      preview_remote_url
    end
  end

  def preview_remote_url(media_attachment)
    if !media_attachment.thumbnail_remote_url.nil?
      ENV['PEERTUBE_PUBLIC'] + ENV['PEERTUBE_FOLDER_PREVIEW'] + media_attachment.thumbnail_remote_url
    else
      media_attachment.thumbnail_remote_url || media_attachment.thumbnail_remote_url
    end
  end

  def title
    case entity_type
    when 'user'
      object.display_name
    when 'group'
      object.title
    when 'page', 'event', 'project'
      object.title
    when 'posts'
      object.text
    end
  end

  def image_url
    case entity_type
    when 'user', 'page'
      object.avatar_media&.show_url || preview_url(object.avatar_media)
    when 'group', 'event', 'project'
      preview_url(object.banner)
    when 'posts'
      preview_url(object.media_attachments.first)
    end
  end

  def description
    case entity_type
    when 'user'
      object.note
    when 'group'
      object.description
    when 'page', 'event'
      object.description
    when 'project'
      object.description_project
    end
  end

  private

  def entity_type
    instance_options[:entity_type]
  end
end
