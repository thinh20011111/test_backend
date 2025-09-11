# frozen_string_literal: true

require 'singleton'

class SuggestionManager
  include Singleton
  include Redisable
  # Maximum number of items stored in a single suggest
  MAX_ITEMS = 400

  # Number of items in the suggest since last reblog of status
  # before the new reblog will be inserted. Must be <= MAX_ITEMS
  # or the tracking sets will grow forever
  REBLOG_FALLOFF = 40

  # Execute block for every active account
  # @yield [Account]
  # @return [void]
  def with_active_accounts(&block)
    Account.joins(:user).where('users.current_sign_in_at > ?', User::ACTIVE_DURATION.ago).find_each(&block)
  end

  # Redis key of a suggest
  # @param [Symbol] type
  # @param [Integer] id
  # @param [Symbol] subtype
  # @return [String]
  def key(type, id, subtype = nil)
    return "suggestion:#{type}:#{id}" unless subtype

    "suggestion:#{type}:#{id}:#{subtype}"
  end

  # Check if the status should not be added to a suggest
  # @param [Symbol] timeline_type
  # @param [Status] status
  # @param [Account|List] receiver
  # @return [Boolean]
  def filter?(timeline_type, entity, receiver)
    case timeline_type
    when 'group'
      filter_from_group?(entity, receiver.id)
    when 'page'
      filter_from_page?(entity, receiver.id)
    when 'event'
      filter_from_event?(entity, receiver.id)
    when 'friendship'
      filter_from_friendship?(entity, receiver.id)
    when 'moment', 'watch', 'home_page', 'home_group'
      filter_from_moment?(entity, receiver.id)
    else
      false
    end
  end

  # Add a group to a account suggestion and send a streaming API update
  # @param [Account] account
  # @param [Group] group
  # @return [Boolean]
  def push_to_suggestion(account, entity, type, score = nil, source_type = nil, source_id = nil)
    return false unless add_to_suggest(type, account.id, entity, score, source_type = nil, source_id = nil)

    trim(type, account.id)
    # PushUpdateWorker.perform_async(account.id, status.id, "timeline:#{account.id}") if push_update_required?("timeline:#{account.id}")
    true
  end

  # Remove a page from a home suggest and send a streaming API update
  # @param [String] type
  # @param [Account] account
  # @param [Model] entity
  # @return [Boolean]
  def unpush_from_suggestion(account, entity, type)
    return false unless remove_from_suggest(type, account.id, entity)
    true
  end

  # Clear all statuses from or mentioning target_account from a suggestion
  # @param [Account] account
  # @param [Account] target_account
  # @return [void]
  def clear_from_suggestion(account, target_account, type)
    timeline_key        = key(type, account.id)
    timeline_status_ids = redis.zrange(timeline_key, 0, -1)
    statuses            = Status.where(id: timeline_status_ids).select(:id, :reblog_of_id, :account_id).to_a
    reblogged_ids       = Status.where(id: statuses.map(&:reblog_of_id).compact, account: target_account).pluck(:id)
    with_mentions_ids   = Mention.active.where(status_id: statuses.flat_map { |s| [s.id, s.reblog_of_id] }.compact, account: target_account).pluck(:status_id)

    target_statuses = statuses.select do |status|
      status.account_id == target_account.id || reblogged_ids.include?(status.reblog_of_id) || with_mentions_ids.include?(status.id) || with_mentions_ids.include?(status.reblog_of_id)
    end

    target_statuses.each do |status|
      unpush_from_suggestion(account, status, type)
    end
  end

  def unpush_from_group(group, into_account)
    timeline_key      = key(:home_group, into_account.id)
    oldest_home_score = redis.zrange(timeline_key, 0, -1).min.to_i || 0
    group.statuses.select('id, reblog_of_id').where('id >= ?', oldest_home_score).reorder(nil).find_each do |status|
      unpush_from_suggestion(into_account, status, :home_group)
    end
  end

  def unpush_from_page(page, into_account)
    timeline_key      = key(:home_page, into_account.id)
    oldest_home_score = redis.zrange(timeline_key, 0, -1).min.to_i || 0
    page.statuses.select('id, reblog_of_id').where('id >= ?', oldest_home_score).reorder(nil).find_each do |status|
      unpush_from_suggestion(into_account, status, :home_page)
    end

    watch_key = key(:watch, into_account.id)
    oldest_watch_score = redis.zrange(watch_key, 0, -1).min.to_i || 0

    page.statuses.with_post_type_watch.select('id, reblog_of_id').where('id >= ?', oldest_watch_score).reorder(nil).find_each do |status|
      unpush_from_suggestion(into_account, status, :watch)
    end

    moment_key = key(:moment, into_account.id)
    oldest_moment_score = redis.zrange(moment_key, 0, -1).min.to_i || 0

    page.statuses.with_post_type_moment.select('id, reblog_of_id').where('id > ?', oldest_moment_score).reorder(nil).find_each do |status|
      unpush_from_suggestion(into_account, status, :moment)
    end

    event_key = key(:event, into_account.id)
    oldest_event_score = redis.zrange(event_key, 0, -1).min.to_i || 0

    page.events.select(:id).where('id > ?', oldest_event_score).reorder(nil).find_each do |event|
      unpush_from_suggestion(into_account, event, :event)
    end

    redis.zrem(key(:page, into_account.id), page.id)
    # page.statuses.where(post_type: :livestream).select('id, reblog_of_id').where('id >= ?', oldest_home_score).reorder(nil).find_each do |status|
    #   unpush_from_suggestion(:livestream, into_account.id, status)
    #   unpush_from_suggestion(:livestream_game, into_account.id, status)
    #   unpush_from_suggestion(:livestream_marketplace, into_account.id, status)
    # end
  end

  def clear_event_suggestion(account, target_account)
    account_key = key(:event, account.id)
    target_account_key = key(:event, target_account.id)
    Event.where(account_id: account.id).find_each do |event|
      redis.zrem(target_account_key, event.id)
    end
    Distribution.where(key: target_account_key, entity_type: 'Event', entity_id: Event.where(account_id: account.id).select(:id)).delete_all
    Event.where(account_id: target_account.id).find_each do |event|
      redis.zrem(account_key, event.id)
    end
    Distribution.where(key: account_key, entity_type: 'Event', entity_id: Event.where(account_id: target_account.id).select(:id)).delete_all
  end

  def distribute_new_user(account_id, first_login)
    home_key = key(:home_page, account_id)
    moment_key = key(:moment, account_id)
    watch_key = key(:watch, account_id)
    event_key = key(:event, account_id)
    page_key = key(:page, account_id)
    group_key = key(:group, account_id)

    unless first_login
      redis.del(home_key)
      redis.del(moment_key)
      redis.del(watch_key)
      redis.del(event_key)
      redis.del(page_key)
      redis.del(group_key)
    end

    account = Account.find(account_id)

    home_statuses = Status.merge(Status.without_replies)
                          .merge(Status.without_distribute_status)
                          .left_outer_joins(:page).where('pages.id IS NULL or (pages.statuses_count > ? and pages.status = ?)', 5, 'active')
                          .left_outer_joins(:group).where('groups.id IS NULL or (groups.inactivate_reason IS NULL AND groups.status = ?)', 'active')
                          .left_outer_joins(:account).where('accounts.suspended_at IS NULL AND accounts.locked = false')
                          .where.not(account_id: account.excluded_from_timeline_account_ids)
                          .where(post_type: :default, visibility: :public, processing: :done, event_id: nil, project_id: nil)
    unless first_login
      home_statuses = home_statuses.merge(Status.without_blocked_page(account_id))
    end
    redis.zadd(home_key, home_statuses.order(id: :desc).limit(300).select(:id).reverse.each_with_index.map { |element, index| [index + 1, element.id.to_s] })

    moment_statuses = Status.merge(Status.without_replies)
                            .where(post_type: :moment, visibility: :public, processing: :done)
                            .merge(Status.without_distribute_status)
                            .left_outer_joins(:page)
                            .where('pages.id IS NULL OR (pages.statuses_count > ? AND pages.status = ?)', 5, 'active')
    unless first_login
      moment_statuses = moment_statuses.merge(Status.without_blocked_page(account_id)).merge(Status.without_blocked_account(account))
    end
    moment_statuses = moment_statuses.where.not(account_id: account_id)
    redis.zadd(moment_key, moment_statuses.order(id: :desc).limit(300).select(:id).reverse.each_with_index.map { |element, index| [index + 1, element.id] })

    watch_statuses = Status.merge(Status.without_replies)
                           .merge(Status.without_distribute_status)
                           .where(post_type: :watch, visibility: :public, processing: :done)
                           .left_outer_joins(:page).where('pages.id IS NULL or (pages.statuses_count > ? and pages.status = ?)', 5, 'active')
                           .order(id: :desc).limit(300).select(:id)
    unless first_login
      watch_statuses = watch_statuses.merge(Status.without_blocked_page(account_id))
    end

    redis.zadd(watch_key, watch_statuses.reverse.each_with_index.map { |element, index| [index + 1, element.id] })

    events = Event.where(start_time: 1.day.from_now..DateTime::Infinity.new)
    unless first_login
      events = events.merge(Event.without_blocked_page(account_id)).merge(Event.without_blocked_account(account))
    end
    redis.zadd(event_key, events.limit(100).select(:id).reverse.each_with_index.map { |element, index| [index + 1, element.id] })

    groups = Group.merge(Group.active).where(is_private: false, status: :active)
                  .where.not(id: GroupAccount.where(account_id: account_id).select(:group_id))
                  .where.not(id: GroupRemovedAccount.where(account_id: account_id).select(:group_id))
                  .order(last_status_at: :desc)
    redis.zadd(group_key, groups.limit(100).select(:id).reverse.each_with_index.map { |element, index| [index + 1, element.id] })

    pages = Page.where(status: 'active').order(like_count: :desc, last_status_at: :desc)
    unless first_login
      pages = pages.merge(Page.without_blocked_page(account_id).without_liked_or_followed_page(account_id))
    end
    redis.zadd(page_key, pages.limit(100).select(:id).reverse.each_with_index.map { |element, index| [index + 1, element.id] })
  end

  private

  # Trim a suggest to maximum size by removing older items
  # @param [Symbol] type
  # @param [Integer] timeline_id
  # @return [void]
  def trim(type, timeline_id)
    timeline_key = key(type, timeline_id)

    # Remove any items past the MAX_ITEMS'th entry in our suggest
    redis.zremrangebyrank(timeline_key, 0, -(SuggestionManager::MAX_ITEMS + 1))

    # Get the score of the REBLOG_FALLOFF'th item in our suggest, and stop
    # tracking anything after it for deduplication purposes.
    falloff_rank  = SuggestionManager::REBLOG_FALLOFF
    falloff_range = redis.zrevrange(timeline_key, falloff_rank, falloff_rank, with_scores: true)
    falloff_score = falloff_range&.first&.last&.to_i

    nil if falloff_score.nil?
  end

  # Check if there is a streaming API client connected
  # for the given suggest
  # @param [String] timeline_key
  # @return [Boolean]
  def push_update_required?(timeline_key)
    redis.exists?("subscribed:#{timeline_key}")
  end

  # Check if the account is blocking or muting any of the given accounts
  # @param [Integer] receiver_id
  # @param [Array<Integer>] account_ids
  # @param [Symbol] context
  def blocks_or_mutes?(receiver_id, account_ids, context)
    Block.where(account_id: receiver_id, target_account_id: account_ids).any? ||
      ([:home, :home_friend, :home_group, :home_page].include?(context) ? Mute.where(account_id: receiver_id, target_account_id: account_ids).any? : Mute.where(account_id: receiver_id, target_account_id: account_ids, hide_notifications: true).any?)
  end

  # Check if status should not be added to the home suggest
  # @param [Status] status
  # @param [Integer] receiver_id
  # @param [Hash] crutches
  # @return [Boolean]
  def filter_from_group?(group, receiver_id)
    return true  unless group.is_visible
    return true  if group.banner_id.nil?
    return true  if group.category_id.nil?
    return true  if group.description.nil?
    return true  if group.member_count < 5
    return true  unless group.inactivate_reason.nil?
    return true  if group.group_removed_accounts.where(account_id: receiver_id).exists?

    false
  end

  # Check if status should not be added to the home suggest
  # @param [Status] status
  # @param [Integer] receiver_id
  # @param [Hash] crutches
  # @return [Boolean]
  def filter_from_page?(page, receiver_id)
    return true if page.like_count < 5
    return true if page.page_blocks.where(account_id: receiver_id).exists?
    false
  end

  # Check if status should not be added to the home suggest
  # @param [Status] status
  # @param [Integer] receiver_id
  # @param [Hash] crutches
  # @return [Boolean]
  def filter_from_event?(event, receiver_id)
    return true if event.users_going_count < 1
    return true if event.account.blocking.where(id: receiver_id).exists?
    return true if event.visibility == 'private'
    return true if !event.account.friends?(receiver_id) && event.visibility == 'friend'
    false
  end

  def filter_from_friendship?(account, receiver_id)
    return true if account.blocking.where(id: receiver_id).exists?
    receiver = Account.find_by!(id: receiver_id)
    return true if receiver.blocking.where(id: account.id).exists?
    false
  end

  # Check if status should not be added to the home suggest
  # @param [Status] status
  # @param [Integer] receiver_id
  # @param [Hash] crutches
  # @return [Boolean]
  def filter_from_status?(status, receiver_id)
    return true  if status.processing.to_s == 'pending'
    return true  if status.reply?
    return true  if status.media_attachments.count != 1
    return true  if status.group_id
    return true  if status.account.blocking.where(id: receiver_id).exists?
    return true  if status.page_id && status.page.page_blocks.where(account_id: receiver_id).exists?

    false
  end

  # Check if status should not be added to the home suggest
  # @param [Status] status
  # @param [Integer] receiver_id
  # @param [Hash] crutches
  # @return [Boolean]
  def filter_from_moment?(status, receiver_id)
    return true  if status.processing.to_s == 'pending'
    return true  if status.reply?
    return true  if status.media_attachments.count != 1
    return true  if status.group_id
    return true  if status.account.blocking.where(id: receiver_id).exists?
    return true  if status.page_id && status.page.page_blocks.where(account_id: receiver_id).exists?
    return true  if status.page_id && BlockPage.where(account_id: receiver_id, page_id: status.page_id).exists?
    return true if WatchHistory.where(status: status, account_id: receiver_id).exists?

    false
  end

  # Adds a status to an account's suggest, returning true if a status was
  # added, and false if it was not added to the suggest. Note that this is
  # an internal helper: callers must call trim or push updates if
  # either action is appropriate.
  # @param [Symbol] timeline_type
  # @param [Integer] account_id
  # @param [Status] status
  # @param [Boolean] aggregate_reblogs
  # @return [Boolean]
  def add_to_suggest(timeline_type, account_id, entity, score = nil, source_type = nil, source_id = nil)
    return false if score.nil?
    timeline_key = key(timeline_type, account_id)
    redis.zadd(timeline_key, score, entity.id)
    @distribution = Distribution.where(entity: entity, key: timeline_key, account_id: account_id, source_type: source_type, source_id: source_id).first_or_initialize

    if @distribution.score != score
      @distribution.score = score
    end

    @distribution.save! if @distribution.changed?
    true
  end

  # Removes an individual status from a suggest, correctly handling cases
  # with reblogs, and returning true if a status was removed. As with
  # `add_to_suggest`, this does not trigger push updates, so callers must
  # do so if appropriate.
  # @param [Symbol] timeline_type
  # @param [Integer] account_id
  # @param [Status] entity
  # @return [Boolean]
  def remove_from_suggest(timeline_type, account_id, entity)
    timeline_key = key(timeline_type, account_id)
    redis.zrem(timeline_key, entity.id)
    Distribution.where(entity: entity, key: timeline_key, account_id: account_id).delete_all
  end
end
