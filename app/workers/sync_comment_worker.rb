# frozen_string_literal: true

class SyncCommentWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(status_id)
    @status = Status.find(status_id)
    return if Comment.where(id: status_id).exists?
    return unless @status.reply?

    parent = @status.thread&.thread || @status.thread
    in_reply_to_id = @status.thread&.thread.present? ? @status.thread.id : nil
    return if parent.nil?
    ActiveRecord::Base.transaction do
      comment = Comment.create!(
        id: @status.id, text: @status.text, account_id: @status.account_id,
        page_owner_id: @status.page_owner_id, status_id: parent.id,
        sensitive: @status.sensitive, in_reply_to_id: in_reply_to_id,
        extra_body: @status.extra_body, created_at: @status.created_at, updated_at: @status.updated_at
      )

      comment_stat = CommentStat.where(comment_id: comment.id).first_or_initialize
      comment_stat.update!(
        replies_count: @status.replies_count,
        favourites_count: @status.favourites_count,
        custom_likes_count: @status.custom_likes_count,
        custom_hahas_count: @status.custom_hahas_count,
        custom_angrys_count: @status.custom_angrys_count,
        custom_loves_count: @status.custom_loves_count,
        custom_sads_count: @status.custom_sads_count,
        custom_wows_count: @status.custom_wows_count,
        custom_yays_count: @status.custom_yays_count,
        created_at: @status.created_at,
        updated_at: @status.updated_at,
        commenters_count: @status.commenters_count
      )

      @status.status_tags.each do |status_tag|
        CommentTag.create!(
          comment_id: @status.id, account_id: status_tag.account_id, entity_id: status_tag.entity_id,
          entity_type: status_tag.entity_type, mentions_status: status_tag.mentions_status,
          created_at: status_tag.created_at, updated_at: status_tag.updated_at
        )
      end

      media_attachments = @status.media_attachments.map do |media_attachment|
        {
          id: media_attachment.id, comment_id: @status.id, account_id: media_attachment.account_id,
          created_at: media_attachment.created_at, updated_at: media_attachment.updated_at,
          file_file_name: media_attachment.file_file_name, file_content_type: media_attachment.file_content_type,
          file_file_size: media_attachment.file_file_size, file_updated_at: media_attachment.file_updated_at,
          remote_url: media_attachment.remote_url, type: media_attachment.type, file_meta: media_attachment.file_meta,
          description: media_attachment.description, blurhash: media_attachment.blurhash,
          processing: media_attachment.processing, file_storage_schema_version: media_attachment.file_storage_schema_version,
          thumbnail_file_name: media_attachment.thumbnail_file_name, thumbnail_content_type: media_attachment.thumbnail_content_type,
          thumbnail_file_size: media_attachment.thumbnail_file_size, thumbnail_updated_at: media_attachment.thumbnail_updated_at,
          thumbnail_remote_url: media_attachment.thumbnail_remote_url, shortcode: media_attachment.shortcode,
          video_id: media_attachment.video_id, attachment_linked: media_attachment.attachment_linked,
          low_quality_video: media_attachment.low_quality_video
        }
      end

      # 🛑 Kiểm tra danh sách trước khi chèn
      if media_attachments.any?
        CommentAttachment.insert_all(media_attachments)
      end

      @status.favourites.each do |favourite|
        CommentFavourite.create!(
          comment_id: @status.id, account_id: favourite.account_id, custom_vote_type: favourite.custom_vote_type,
          page_id: favourite.page_id, created_at: favourite.created_at, updated_at: favourite.updated_at
        )
      end
    end
  end
end
