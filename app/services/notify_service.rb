# frozen_string_literal: true

class NotifyService < BaseService
  def call(recipient, type, activity, from_account_id = nil, activity_class_name = nil, page_owner_id = nil, data_template = nil)
    @recipient    = recipient
    @activity     = activity
    @notification = if (%w(notification_template update_delivery_address) +
                        Notification::PAYMENT_TYPES + Notification::COURSE_TYPES +
                        Notification::ORDER_TYPES + Notification::PRODUCT_TYPES +
                        Notification::CAMPAIGN_TYPES + Notification::COMPLAIN_TYPES +
                        Notification::BRAND_TYPES + Notification::REFUND_REQUEST_TYPES +
                        Notification::COMPLAIN_REPORT_MK_TYPES).include?(type.to_s)
                      Notification.new(account: @recipient, type: type, activity_id: activity, activity_type: activity_class_name, from_account_id: from_account_id, page_owner_id: page_owner_id, data_template: data_template)
                    else
                      Notification.new(account: @recipient, type: type, activity: @activity, page_owner_id: page_owner_id, data_template: data_template)
                    end

    if (%w(order course event project new_rating response_account_request poll response_reported_status approved_report_violation approved_complain_report rejected_complain_report) + Notification::COURSE_TYPES + Notification::COMPLAIN_REPORT_MK_TYPES).include?(type.to_s)
      @notification.from_account_id = from_account_id
    end

    unless @notification.source_id.nil?
      @check_notification = Notification.where(account: @recipient, type: type, source_id: @notification.source_id).first
      @check_notification&.destroy
    end
    return if recipient.user.nil? || blocked?

    @notification_dup = if activity.instance_of?(Integer)
                          Notification.find_by(account_id: @recipient.id, activity_id: activity, type: type, from_account_id: from_account_id)
                        elsif %w(friend_birthday response_reported_status).include?(type.to_s)
                          Notification.find_by(activity_id: activity.id, type: type, activity_type: 'Account', account_id: recipient.id, from_account_id: activity.id)
                        else
                          Notification.find_by(activity_id: activity.id, type: type, account_id: activity.account_id)
                        end
    @notification_dup&.destroy unless @notification_dup.nil?

    create_notification!

    push_notification!
    push_to_conversation! if direct_message?
    send_email! if email_enabled?
  rescue ActiveRecord::RecordInvalid
    nil
  end

  private

  def blocked_verification_blood_donation?
    false
  end

  def blocked_request_return_product?
    false
  end

  def blocked_accepted_refund?
    false
  end

  def blocked_rejected_feed_back_bad_status?
    false
  end

  def blocked_bad_comment?
    false
  end

  def blocked_approved_feedback?
    false
  end

  def blocked_emso_rejected_refund?
    false
  end

  def blocked_product_status?
    false
  end

  def blocked_emso_approved_refund?
    false
  end

  def blocked_status_refund_request?
    false
  end

  def blocked_new_comment_refund_request?
    false
  end

  def blocked_approved_feed_back_bad_status?
    false
  end

  def blocked_approved_report_course?
    false
  end

  def blocked_mention?
    FeedManager.instance.filter?(:mentions, @notification.mention.status, @recipient)
  end

  def blocked_approved_change_title?
    false
  end

  def blocked_rejected_change_title?
    false
  end

  def blocked_approved_report_violation?
    false
  end

  def blocked_approved_music?
    false
  end

  def blocked_rejected_music?
    false
  end

  def blocked_approved_playlist?
    false
  end

  def blocked_rejected_playlist?
    false
  end

  def blocked_status_tag?
    FeedManager.instance.filter?(:mentions, @notification.status_tag.status, @recipient)
  end

  def blocked_comment_tag?
    false
  end

  def blocked_comment_favourite?
    false
  end

  def blocked_status?
    # return true if Notification.where(type: :status, account: @recipient, from_account: @notification.from_account, created_at: (Time.now.utc - 1.hour)..DateTime::Infinity.new).exists?
    false
  end

  def blocked_comment?
    # return true if Notification.where(type: :comment, from_account: @notification.from_account, created_at: (Time.now.utc - 1.hour)..DateTime::Infinity.new).exists?
    false
  end

  def blocked_pending_status?
    false
  end

  def blocked_group_pending_status?
    false
  end

  def blocked_group_status_alert?
    false
  end

  def blocked_page_status_alert?
    false
  end

  def blocked_group_reported_status?
    false
  end

  def blocked_favourite?
    false
  end

  def blocked_follow?
    false
  end

  def blocked_reblog?
    false
  end

  def blocked_follow_request?
    false
  end

  def blocked_poll?
    false
  end

  def blocked_group_invitation?
    false
  end

  def blocked_accept_group_invitation?
    false
  end

  def blocked_group_invitation_host?
    false
  end

  def blocked_accept_group_invitation_host?
    false
  end

  def blocked_moderator_group_invitation_host?
    false
  end

  def blocked_accept_moderator_group_invitation_host?
    false
  end

  def blocked_moderator_page_invitation?
    false
  end

  def blocked_admin_page_invitation?
    false
  end

  def blocked_accept_admin_page_invitation?
    false
  end

  def blocked_accept_moderator_page_invitation?
    false
  end

  def blocked_page_invitation_follow?
    false
  end

  def blocked_accept_page_invitation_follow?
    false
  end

  def blocked_page_follow?
    false
  end

  def blocked_accept_page_follow?
    false
  end

  def blocked_friendship_request?
    false
  end

  def blocked_accept_friendship_request?
    false
  end

  def blocked_event_invitation?
    false
  end

  def blocked_accept_event_invitation?
    false
  end

  def blocked_accept_follow_event_invitation?
    false
  end

  def blocked_event_invitation_host?
    false
  end

  def blocked_accept_event_invitation_host?
    false
  end

  def blocked_music_invitation_author?
    false
  end

  def blocked_accept_music_invitation_author?
    false
  end

  def blocked_product_invitation?
    false
  end

  def blocked_accept_product_invitation?
    false
  end

  def blocked_course_invitation?
    false
  end

  def blocked_accept_course_invitation?
    false
  end

  def blocked_course_invitation_host?
    false
  end

  def blocked_accept_course_invitation_host?
    false
  end

  def blocked_approved_course?
    false
  end

  def blocked_rejected_course?
    false
  end

  def blocked_project_invitation?
    false
  end

  def blocked_accept_project_invitation?
    false
  end

  def blocked_project_invitation_host?
    false
  end

  def blocked_accept_project_invitation_host?
    false
  end

  def blocked_project_donate?
    false
  end

  def blocked_approved_project?
    false
  end

  def blocked_rejected_project?
    false
  end

  def blocked_destroy_project?
    false
  end

  def blocked_recruit_invitation?
    false
  end

  def blocked_accept_recruit_invitation?
    false
  end

  def blocked_recruit_apply?
    false
  end

  def blocked_recruit_follower?
    false
  end

  def blocked_accept_recruit_apply?
    false
  end

  def blocked_group_join_request?
    false
  end

  def blocked_approved_group_join_request?
    false
  end

  def blocked_approved_group_status?
    false
  end

  def blocked_rejected_group_status?
    false
  end

  def blocked_created_status?
    false
  end

  def blocked_bad_status?
    false
  end

  def blocked_deleted_status?
    false
  end

  def blocked_approved_identity_verification?
    false
  end

  def blocked_rejected_identity_verification?
    false
  end

  def blocked_approved_page_identity_verification?
    false
  end

  def blocked_rejected_page_identity_verification?
    false
  end

  def blocked_approved_earn_money?
    false
  end

  def blocked_rejected_earn_money?
    false
  end

  def blocked_family_member?
    false
  end

  def blocked_approved_family_member?
    false
  end

  def blocked_rejected_family_member?
    false
  end

  def blocked_event?
    false
  end

  def blocked_project?
    false
  end

  def blocked_course?
    false
  end

  def blocked_account_relationship?
    false
  end

  def blocked_status_donate?
    false
  end

  def blocked_music_donate?
    false
  end

  def blocked_donate?
    false
  end

  def blocked_new_order?
    false
  end

  def blocked_cancel_order?
    false
  end

  def blocked_update_order_status?
    false
  end

  def blocked_history_finance?
    false
  end

  def blocked_approved_merchant_payment_request?
    false
  end

  def blocked_new_shop_balance?
    false
  end

  def blocked_new_pending_balance?
    false
  end

  def blocked_shop_pending_balance?
    false
  end

  def blocked_new_campaign?
    false
  end

  def blocked_new_complain?
    false
  end

  def blocked_approved_complain?
    false
  end

  def blocked_rejected_complain?
    false
  end

  def blocked_approved_complain_report?
    false
  end

  def blocked_rejected_complain_report?
    false
  end

  def blocked_new_rating?
    false
  end

  def blocked_remove_product_rating?
    false
  end

  def blocked_notification_template?
    false
  end

  def blocked_accept_reported_status?
    false
  end

  def blocked_response_account_request?
    false
  end

  def blocked_response_reported_status?
    false
  end

  def blocked_update_delivery_address?
    false
  end

  def blocked_approved_custom_brand?
    false
  end

  def blocked_rejected_custom_brand?
    false
  end

  def blocked_friend_birthday?
    false
  end

  def blocked_group_status_posted?
    false
  end

  def blocked_rejected_complain_report_marketplace?
    false
  end

  def blocked_approved_complain_report_marketplace?
    false
  end

  def blocked_receive_auto_payment?
    false
  end

  def following_sender?
    return @following_sender if defined?(@following_sender)
    @following_sender = @recipient.following?(@notification.from_account) || @recipient.requested?(@notification.from_account)
  end

  def optional_non_follower?
    @recipient.user.settings.interactions['must_be_follower']  && !@notification.from_account.following?(@recipient)
  end

  def optional_non_following?
    @recipient.user.settings.interactions['must_be_following'] && !following_sender?
  end

  def message?
    @notification.type == :mention
  end

  def direct_message?
    message? && @notification.target_status.direct_visibility?
  end

  # Returns true if the sender has been mentionned by the recipient up the thread
  def response_to_recipient?
    return false if @notification.target_status.in_reply_to_id.nil?

    # Using an SQL CTE to avoid unneeded back-and-forth with SQL server in case of long threads
    !Status.count_by_sql([<<-SQL.squish, id: @notification.target_status.in_reply_to_id, recipient_id: @recipient.id, sender_id: @notification.from_account.id]).zero?
      WITH RECURSIVE ancestors(id, in_reply_to_id, replying_to_sender) AS (
          SELECT
            s.id, s.in_reply_to_id, (CASE
              WHEN s.account_id = :recipient_id THEN
                EXISTS (
                  SELECT *
                  FROM mentions m
                  WHERE m.silent = FALSE AND m.account_id = :sender_id AND m.status_id = s.id
                )
              ELSE
                FALSE
             END)
          FROM statuses s
          WHERE s.id = :id
        UNION ALL
          SELECT
            s.id,
            s.in_reply_to_id,
            (CASE
              WHEN s.account_id = :recipient_id THEN
                EXISTS (
                  SELECT *
                  FROM mentions m
                  WHERE m.silent = FALSE AND m.account_id = :sender_id AND m.status_id = s.id
                )
              ELSE
                FALSE
             END)
          FROM ancestors st
          JOIN statuses s ON s.id = st.in_reply_to_id
          WHERE st.replying_to_sender IS FALSE
      )
      SELECT COUNT(*)
      FROM ancestors st
      JOIN statuses s ON s.id = st.id
      WHERE st.replying_to_sender IS TRUE AND s.visibility = 3
    SQL
  end

  def from_staff?
    @notification.from_account.local? && @notification.from_account.user.present? && @notification.from_account.user.staff?
  end

  def optional_non_following_and_direct?
    direct_message? &&
      @recipient.user.settings.interactions['must_be_following_dm'] &&
      !following_sender? &&
      !response_to_recipient?
  end

  def hellbanned?
    if @notification.from_account
      @notification.from_account.silenced? && !following_sender?
    end
  end

  def from_self?
    if @notification.from_account
      @recipient.id == @notification.from_account.id
    end
  end

  def domain_blocking?
    if @notification.from_account
      @recipient.domain_blocking?(@notification.from_account.domain) && !following_sender?
    end
  end

  def blocked?
    blocked   = @recipient.suspended? # Skip if the recipient account is suspended anyway
    blocked ||= from_self? && ![:poll, :created_status, :update_delivery_address, :bad_status, :deleted_status, :friend_birthday, :bad_comment].include?(@notification.type) # Skip for interactions with self

    return blocked if message? && from_staff?

    blocked ||= domain_blocking?
    # Skip for domain blocked accounts
    blocked ||= @recipient.blocking?(@notification.from_account) # Skip for blocked accounts
    blocked ||= @recipient.muting_notifications?(@notification.from_account)
    blocked ||= hellbanned?                                      # Hellban
    blocked ||= optional_non_follower?                           # Options
    blocked ||= optional_non_following?                          # Options
    blocked ||= optional_non_following_and_direct?               # Options
    blocked ||= conversation_muted?
    blocked ||= send("blocked_#{@notification.type}?")           # Type-dependent filters
    blocked
  end

  def conversation_muted?
    if @notification.target_status
      @recipient.muting_conversation?(@notification.target_status.conversation)
    else
      false
    end
  end

  def check_special_type?
    (%w(notification_template update_delivery_address) + Notification::PAYMENT_TYPES + Notification::COURSE_TYPES + Notification::ORDER_TYPES + Notification::PRODUCT_TYPES + Notification::CAMPAIGN_TYPES + Notification::BRAND_TYPES + Notification::REFUND_REQUEST_TYPES + Notification::COMPLAIN_REPORT_MK_TYPES).include?(@notification.type.to_s)
  end

  def create_notification!
    @notification.save!
  end

  def push_notification!
    return if !check_special_type? && @notification.activity.nil?

    $redis.publish("timeline:#{@recipient.id}:notifications", Oj.dump(event: :notification, payload: InlineRenderer.render(@notification, @recipient, :notification)))
    send_push_notifications!
  end

  def push_to_conversation!
    return if @notification.activity.nil?
    AccountConversation.add_status(@recipient, @notification.target_status)
  end

  def send_push_notifications!
    # subscriptions_ids = ::Web::PushSubscription.where(user_id: @recipient.user.id)
    #                                            .select { |subscription| subscription.pushable?(@notification) }
    #                                            .map(&:id)

    ::Web::PushEmsoNotificationWorker.perform_async(@recipient.user.id, @notification.id)
    Mobile::PushAppNotificationWorker.perform_async(@recipient.user.id, @notification.id)
    # ::Web::PushEmsoNotificationWorker.push_bulk([@recipient.user.id]) do |subscription_id|
    #   [subscription_id, @notification.id]
    # end
  end

  def send_email!
    return if @notification.activity.nil?
    NotificationMailer.public_send(@notification.type, @recipient, @notification).deliver_later(wait: 2.minutes)
  end

  def email_enabled?
    @recipient.user.settings.notification_emails[@notification.type.to_s]
  end
end
