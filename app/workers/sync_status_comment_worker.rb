# frozen_string_literal: true

class SyncStatusCommentWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(comment_id)
    @comment = Comment.find(comment_id)

    return if Status.where(id: comment_id).exists?

    ActiveRecord::Base.transaction do
      status = Status.create!(
        id: @comment.id, text: @comment.text, account_id: @comment.account_id,
        page_owner_id: @comment.page_owner_id, in_reply_to_id: @comment.in_reply_to_id || @comment.status_id,
        sensitive: @comment.sensitive, extra_body: @comment.extra_body,
        created_at: @comment.created_at, updated_at: @comment.updated_at
      )

      status_stat = StatusStat.where(status_id: status.id).first_or_initialize
      status_stat.update!(
        replies_count: @comment.replies_count,
        favourites_count: @comment.favourites_count,
        custom_likes_count: @comment.custom_likes_count,
        custom_hahas_count: @comment.custom_hahas_count,
        custom_angrys_count: @comment.custom_angrys_count,
        custom_loves_count: @comment.custom_loves_count,
        custom_sads_count: @comment.custom_sads_count,
        custom_wows_count: @comment.custom_wows_count,
        custom_yays_count: @comment.custom_yays_count,
        created_at: @comment.created_at,
        updated_at: @comment.updated_at,
        commenters_count: @comment.commenters_count
      )

      @comment.comment_tags.each do |comment_tag|
        StatusTag.create!(
          status_id: status.id, account_id: comment_tag.account_id, entity_id: comment_tag.entity_id,
          entity_type: comment_tag.entity_type, mentions_status: comment_tag.mentions_status,
          created_at: comment_tag.created_at, updated_at: comment_tag.updated_at
        )
      end

      media_attachments = @comment.comment_attachments.map do |attachment|
        {
          id: attachment.id, status_id: @comment.id, account_id: attachment.account_id,
          created_at: attachment.created_at, updated_at: attachment.updated_at,
          file_file_name: attachment.file_file_name, file_content_type: attachment.file_content_type,
          file_file_size: attachment.file_file_size, file_updated_at: attachment.file_updated_at,
          remote_url: attachment.remote_url || '', type: attachment.type, file_meta: attachment.file_meta,
          description: attachment.description, blurhash: attachment.blurhash,
          processing: attachment.processing, file_storage_schema_version: attachment.file_storage_schema_version,
          thumbnail_file_name: attachment.thumbnail_file_name, thumbnail_content_type: attachment.thumbnail_content_type,
          thumbnail_file_size: attachment.thumbnail_file_size, thumbnail_updated_at: attachment.thumbnail_updated_at,
          thumbnail_remote_url: attachment.thumbnail_remote_url, shortcode: attachment.shortcode,
          video_id: attachment.video_id, attachment_linked: attachment.attachment_linked,
          low_quality_video: attachment.low_quality_video
        }
      end

      if media_attachments.any?
        MediaAttachment.insert_all(media_attachments)
      end

      @comment.comment_favourites.each do |favourite|
        Favourite.create(
          status_id: status.id, account_id: favourite.account_id, custom_vote_type: favourite.custom_vote_type,
          page_id: favourite.page_id, created_at: favourite.created_at, updated_at: favourite.updated_at
        )
      end
    end
  end
end
