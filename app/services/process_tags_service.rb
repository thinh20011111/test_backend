# frozen_string_literal: true

class ProcessTagsService < BaseService
  include Payloadable

  # Scan status for mentions and fetch remote mentioned users, create
  # local mention pointers, send Salmon notifications to mentioned
  # remote users
  # @param [Status] status
  def call(status, mention_ids = [], tags = [])
    return unless status.local?

    @status = status

    if tags
      status.status_tags.destroy_all
      tags_data = tags.map do |tag|
        need_review = true
        if tag[:type] == 'user'
          mentioned_account = Account.find(tag[:entity_id])
          # Bạn có thể thêm điều kiện kiểm tra cho silent ở đây
          need_review = mentioned_account.id != @status.account_id && mentioned_account.account_setting.review_tag_on_profile
        end
        { **tag, silent: need_review, mentions_status: need_review ? 'pending' : 'approved', account_id: status.account_id, status_id: status.id }
      end

      StatusTag.insert_all(tags_data) if tags_data.present?
      # abort  status.status_tags.inspect
      StatusTagNotificationWorker.perform_async(@status.id, mention_ids.to_json)

    end
  end

  private

  def mention_undeliverable?(mentioned_account)
    mentioned_account.nil? || (!mentioned_account.local? && mentioned_account.ostatus?)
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

  def activitypub_json
    return @activitypub_json if defined?(@activitypub_json)
    @activitypub_json = Oj.dump(serialize_payload(ActivityPub::ActivityPresenter.from_status(@status), ActivityPub::ActivitySerializer, signer: @status.account))
  end

  def resolve_account_service
    ResolveAccountService.new
  end
end
