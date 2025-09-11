# frozen_string_literal: true

class CommentTagNotificationWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  sidekiq_options queue: 'push'

  def perform(comment_id, mention_ids_json)
    comment = Comment.find(comment_id)
    mention_ids = JSON.parse(mention_ids_json)
    status = comment.status
    if status.group_id
      @group = Group.find(comment.group_id)
    end

    comment.comment_tags.includes(:entity).each do |mention|
      if mention[:entity_type] == Account.name && !mention_ids&.include?(mention[:entity_id])
        if @group.present? && !@group&.group_accounts&.pluck(:account_id)&.include?(mention[:entity_id]) && @group&.is_private
          true
        elsif status.visibility == 'private'
          true
        elsif AllowNotificationPost.where(status_id: status.id, account_id: mention.entity_id, allow: false).exists?
          true
        else
          create_notification(mention)
        end
      end
    end
  rescue ActiveRecord::RecordNotFound
    true
  end

  def create_notification(tag)
    tag_account = tag.entity

    if tag_account.local?
      # LocalNotificationWorker.perform_async(tag_account.id, tag.id, tag.class.name, :comment_tag)
      LocalNotificationProducer.call({ receiver_account_id: tag_account.id, activity_id: tag.id, activity_class_name: tag.class.name, type: :comment_tag })
    elsif tag_account.activitypub?
      ActivityPub::DeliveryWorker.perform_async(activitypub_json, tag.comment.account_id, tag_account.inbox_url, { synchronize_followers: !tag.comment.distributable? })
    end
  end
end
