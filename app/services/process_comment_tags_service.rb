# frozen_string_literal: true

class ProcessCommentTagsService < BaseService
  include Payloadable

  # Scan comment for mentions and fetch remote mentioned users, create
  # local mention pointers, send Salmon notifications to mentioned
  # remote users
  # @param [Comment] comment
  def call(comment, mention_ids = [], tags = [])
    @comment = comment

    if tags
      comment.comment_tags.destroy_all
      tags_data = tags.map do |tag|
        need_review = true
        # if tag[:type] == 'user'
        #   mentioned_account = Account.find(tag[:entity_id])
        #   # Bạn có thể thêm điều kiện kiểm tra cho silent ở đây
        #   need_review = mentioned_account.id != @comment.account_id && mentioned_account.account_setting.review_tag_on_profile
        # end
        { **tag, mentions_status: need_review ? 'pending' : 'approved', account_id: comment.account_id, comment_id: comment.id }
      end

      CommentTag.insert_all(tags_data) if tags_data.present?
      # abort  comment.comment_tags.inspect
      CommentTagNotificationWorker.perform_async(@comment.id, mention_ids.to_json)

    end
  end
end
