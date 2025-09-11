# frozen_string_literal: true

class ReblogService < BaseService
  include Authorization
  include Payloadable

  # Reblog a status and notify its remote author
  # @param [Account] account Account to reblog from
  # @param [Status] reblogged_status Status to be reblogged
  # @param [Hash] options
  # @option [String]  :visibility
  # @option [Boolean] :with_rate_limit
  # @return [Status]
  def call(account, reblogged_status, options = {})
    reblogged_status = reblogged_status.reblog if reblogged_status.reblog?
    @options = options
    @account = account
    @reblogged_status = reblogged_status
    @mention_ids = @options[:mention_ids]
    @tags = @options[:tags]
    @distribute = !share_within_two_hours?
    @text = @options[:status] || ''
    authorize_with account, reblogged_status, :reblog?

    # reblog = account.statuses.find_by(reblog: reblogged_status)
    # return reblog unless reblog.nil?

    @visibility = if reblogged_status.hidden?
                    reblogged_status.visibility
                  else
                    options[:visibility] || account.user&.setting_default_privacy
                  end

    if @options[:group_id]
      set_group
    elsif @options[:page_id]
      set_page
    end

    validate_target_account!
    if @options[:page_id].blank? || @options[:group_id].blank? || @options[:event_id].blank? || @options[:project_id].blank?
      @options[:target_account_id] = @account.id
    end
    validate_mention!
    preprocess_attributes!

    reblog = account.statuses.create!(status_attributes.merge(reblog: reblogged_status))
    @reblog = reblog
    if @group&.monitored_keywords
      keywords = @group.monitored_keywords.filter { |k| status_attributes[:text].include? k }
      if keywords.present?
        GroupStatusAlert.create!(group: @group, status: reblog, keywords: keywords)
      end
    end

    if @group && reblog.visibility.to_s == 'pending'
      GroupNotificationAdminWorker.perform_async(@group.id, reblog.id, :group_pending_status)
    end

    Trends.tags.register(reblog)
    Trends.links.register(reblog)

    last_distribution_at = if reblog.page_owner_id.nil?
                             reblog.account.account_stat.last_distribution_at
                           else
                             reblog.page_owner.last_distribution_at
                           end

    if reblogged_status.distribution_status? && reblogged_status.creator_identity_verified? || reblog.target_account.present? && (((last_distribution_at <= (reblog.created_at + 10.minutes)) || reblog.page_owner_id.nil?) && @distribute)
      if reblog.page_owner_id.nil?
        reblog.account.account_stat.update(last_distribution_at: reblog.created_at)
      else
        reblog.page_owner.update(last_distribution_at: reblog.created_at)
      end
      TextClassificationWorker.perform_async(reblog.id)
    end

    create_notification(reblog)
    bump_potential_friendship(account, reblog)
    process_mentions_service.call(reblog, @mention_ids)
    process_tags_service.call(reblog, @mention_ids, @tags)

    reblog
  end

  private

  def share_within_two_hours?
    Status.where(reblog_of_id: @reblogged_status.id, account_id: @account.id).where('created_at >= ?', 2.hours.ago).exists?
  end

  def validate_mention!
    raise Mastodon::ValidationError, I18n.t('Mentions too many') if @options[:mention_ids] && @options[:mention_ids].size > 50
    raise Mastodon::ValidationError, I18n.t('Tags too many') if @options[:tags] && @options[:tags].size > 50
  end

  def process_mentions_service
    ProcessMentionsService.new
  end

  def process_tags_service
    ProcessTagsService.new
  end

  def set_group
    # If this is a reply, we want the group to be the same group that the status we're
    # replying to has set to keep a consistent thread.
    #
    # If it's not a reply, use the group_id from options, since this is a top-level status.
    @group = Rails.cache.fetch("group-#{@options[:group_id]}") { Group.find(@options[:group_id]) }
    # Write `group_id` back into `@options`, since scheduled statuses uses it
  end

  def set_page
    if (page_id = @options[:page_id]).present?
      @page = Rails.cache.fetch("page-#{page_id}") { Page.find(page_id) }
      @options[:visibility] = :public
    end
  end

  def validate_target_account!
    return if @options[:target_account_id].nil?
    raise Mastodon::ValidationError, 'Bad Request' if @page || @group || @event
    @target_account = Rails.cache.fetch("current_account-#{@options[:target_account_id]}", expires_in: 1.day) { Account.find(@options[:target_account_id]) }
    raise Mastodon::ValidationError, 'Không có quyền' if !@account.friends?(@target_account) || @target_account.account_setting&.allow_post_status == 'private'
  end

  def create_notification(reblog)
    reblogged_status = reblog.reblog

    if reblogged_status.account.local?
      account_relationships = AccountRelationshipsPresenter.new([reblogged_status.account_id], reblog.account_id)
      mutual_friend_count = account_relationships.mutual_friend_count[reblogged_status.account_id] || 0

      if reblogged_status.account.account_setting&.public_post_notification == 'public' || (reblogged_status.account.account_setting&.public_post_notification == 'friend_of_friend' && (reblogged_status.account.friends?(reblog.account_id) || !mutual_friend_count.zero?))
        # LocalNotificationWorker.perform_async(reblogged_status.account_id, reblog.id, reblog.class.name, :reblog)
        LocalNotificationProducer.call({ receiver_account_id: reblogged_status.account_id, activity_id: reblog.id, activity_class_name: reblog.class.name, type: :reblog })
      end
    elsif reblogged_status.account.activitypub? && !reblogged_status.account.following?(reblog.account)
      ActivityPub::DeliveryWorker.perform_async(build_json(reblog), reblog.account_id, reblogged_status.account.inbox_url)
    end
  end

  def bump_potential_friendship(account, reblog)
    ActivityTracker.increment('activity:interactions')

    return if account.following?(reblog.reblog.account_id)

    PotentialFriendshipTracker.record(account.id, reblog.reblog.account_id, :reblog)
  end

  def build_json(reblog)
    Oj.dump(serialize_payload(ActivityPub::ActivityPresenter.from_status(reblog), ActivityPub::ActivitySerializer, signer: reblog.account))
  end

  def preprocess_attributes!
    if @group && @page.nil?
      if @group.inactivate_reason
        raise Mastodon::ValidationError, 'Nhóm đã tạm dừng.'
      end

      if @group.group_removed_accounts.where(account_id: @account.id).exists?
        raise Mastodon::ValidationError, 'Tài khoản đã bị xoá khỏi nhóm.'
      end
      @group_account = Rails.cache.fetch("group_account-#{@group[:id]}-#{@account[:id]}") do
        GroupAccount.where(group_id: @group[:id], account_id: @account[:id]).select(:id, :role).first&.attributes
      end
      if @group_account.nil?
        raise Mastodon::ValidationError, 'Không phải thành viên của nhóm'
      end

      if @group_account && @group_account[:role] != 'admin' && status_attributes[:in_reply_to_id].nil?
        if @group[:post_approval_setting] == 'ADMIN_ONLY'
          raise Mastodon::ValidationError, 'Chỉ có admin mới có quyền đăng bài'
        elsif @group[:post_permission_setting] == 'ADMIN_ONLY'
          @visibility = :pending
        end
      end
    end

    if @page && @group.nil? && !@page.page_accounts.where(account_id: @account.id, role: [:admin, :moderator, :owner]).exists?
      raise Mastodon::ValidationError, 'Không phải quản trị viên của page'
    end
  rescue ArgumentError
    raise ActiveRecord::RecordInvalid
  end

  def status_attributes
    {
      text: @text,
      visibility: @visibility,
      place_id: @options[:place_id] || nil,
      status_activity_id: @options[:status_activity_id] || nil,
      language: language_from_option(@options[:language]) || @account.user&.setting_default_language&.presence || LanguageDetector.instance.detect(@text, @account),
      group: @group,
      page: @page,
      page_owner_id: @page.nil? ? nil : @options[:page_owner_id],
      rate_limit: @options[:with_rate_limit],
      target_account_id: @options[:target_account_id],
      post_category_id: @distribute ? 288 : 2,
      share_status_account_id: share_status_account,
      share_status_page_id: share_status_page,
    }.compact
  end

  def language_from_option(str)
    ISO_639.find(str)&.alpha2
  end

  def share_status_account
    return @reblogged_status.event.account_id if @reblogged_status.event_id.present?
    return @reblogged_status.shared_event.account_id if @reblogged_status.shared_event.present?
    return @reblogged_status.shared_recruit.account_id if @reblogged_status.shared_recruit.present?
    return @reblogged_status.project.account_id if @reblogged_status.project_id.present?
    return @reblogged_status.shared_project.account_id if @reblogged_status.shared_project.present?
    if @reblogged_status.share_product_or_course.present? && @reblogged_status.share_product_or_course['entity_type'] == 'Course'
      @reblogged_status.share_product_or_course['account_id']
    end
  end

  def share_status_page
    return @reblogged_status.event.page_id if @reblogged_status.event_id.present?
    return @reblogged_status.shared_event.page_id if @reblogged_status.shared_event.present?
    return @reblogged_status.shared_recruit.page_id if @reblogged_status.shared_recruit.present?
    return @reblogged_status.project.page_id if @reblogged_status.project_id.present?
    return @reblogged_status.shared_project.page_owner_id if @reblogged_status.shared_project.present?
    if @reblogged_status.share_product_or_course.present? && @reblogged_status.share_product_or_course['entity_type'] == 'Course'
      @reblogged_status.share_product_or_course['page_owner_id']
    end
  end
end
