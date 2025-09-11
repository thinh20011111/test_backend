# frozen_string_literal: true

class StatusTagNotificationWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  sidekiq_options queue: 'push'

  def perform(status_id, mention_ids_json)
    status = Status.find(status_id)
    mention_ids = JSON.parse(mention_ids_json)

    parent_status = Status.find_by(id: status.in_reply_to_id)
    if status.group_id
      @group = Group.find(status.group_id)
    elsif parent_status.present?
      group_id = parent_status&.group_id
      if group_id.present?
        @group = Group.find(group_id)
      end
    end

    status.status_tags.includes(:entity).each do |mention|
      if mention[:entity_type] == Account.name && !mention_ids&.include?(mention[:entity_id])
        if @group.present? && !@group&.group_accounts&.pluck(:account_id)&.include?(mention[:entity_id]) && @group&.is_private
          true
        elsif status.visibility == 'private' || (parent_status.present? && parent_status.visibility == 'private')
          true
        elsif AllowNotificationPost.where(status_id: status.in_reply_to_id, account_id: mention.entity_id, allow: false).exists?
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
      # LocalNotificationWorker.perform_async(tag_account.id, tag.id, tag.class.name, :status_tag)
      LocalNotificationProducer.call({ receiver_account_id: tag_account.id, activity_id: tag.id, activity_class_name: tag.class.name, type: :status_tag })
    elsif tag_account.activitypub?
      ActivityPub::DeliveryWorker.perform_async(activitypub_json, tag.status.account_id, tag_account.inbox_url, { synchronize_followers: !tag.status.distributable? })
    end
  end
end
