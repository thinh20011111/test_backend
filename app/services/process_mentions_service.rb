# frozen_string_literal: true

class ProcessMentionsService < BaseService
  include Payloadable

  # Scan status for mentions and fetch remote mentioned users, create
  # local mention pointers, send Salmon notifications to mentioned
  # remote users
  # @param [Status] status
  def call(status, mention_ids = [], updating = false)
    return unless status.local?

    @status = status

    if mention_ids.present?
      mentions = []
      @status.mentions.where.not(account_id: mention_ids).destroy_all
      mention_ids.map do |mention_id|
        mentioned_account = Account.find(mention_id)
        if mention_undeliverable?(mentioned_account)
          begin
            mentioned_account = resolve_account_service.call(Regexp.last_match(1))
          rescue Webfinger::Error, HTTP::Error, OpenSSL::SSL::SSLError, Mastodon::UnexpectedResponseError
            mentioned_account = nil
          end
        end
        if mention_undeliverable?(mentioned_account) || mentioned_account&.suspended?
          return false
        end
        need_review = mentioned_account.id != @status.account_id && mentioned_account.account_setting.review_tag_on_profile

        mentions_status = need_review ? 'pending' : 'approved'
        mention = mentioned_account.mentions.new(status: status, mentions_status: mentions_status, silent: need_review)
        mentions << mention if mention.save && (@status.group_id.nil? || !@status.group.is_private || @status.group.group_accounts.where(account_id: mention_id).exists?)
      end
      mentions.each { |mention| create_notification(mention) }
    elsif updating
      @status.mentions.destroy_all
    else
      mentions = @status.mentions
      mentions = mentions.where(account_id: @status.group.group_accounts.pluck(:account_id)) if @status.group_id.present? && @status.group.is_private
      mentions.each { |mention| create_notification(mention) }
    end
  end

  private

  def mention_undeliverable?(mentioned_account)
    mentioned_account.nil? || (!mentioned_account.local? && mentioned_account.ostatus?)
  end

  def create_notification(mention)
    mentioned_account = mention.account

    if mentioned_account.local?
      # LocalNotificationWorker.perform_async(mentioned_account.id, mention.id, mention.class.name, :mention)
      LocalNotificationProducer.call({ receiver_account_id: mentioned_account.id, activity_id: mention.id, activity_class_name: mention.class.name, type: :mention })

    elsif mentioned_account.activitypub?
      ActivityPub::DeliveryWorker.perform_async(activitypub_json, mention.status.account_id, mentioned_account.inbox_url, { synchronize_followers: !mention.status.distributable? })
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
