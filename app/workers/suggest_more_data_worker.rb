# frozen_string_literal: true

class SuggestMoreDataWorker
  include Redisable
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  sidekiq_options queue: 'suggestion'

  def perform(account_id, key, limit = 300)
    account = Account.find(account_id)
    case key
    when SuggestionManager.instance.key('home_page', account_id)
      statuses = Status.unscoped
                       .left_outer_joins(:page).where('pages.statuses_count > ? AND pages.status = ?', 5, 'active')
                       .where(post_type: :default, processing: :done, visibility: :public)
                       .where.not(page_id: account.excluded_from_timeline_page_ids)
                       .where('backdated_timestamp > ?', Mastodon::Snowflake.id_at(2.weeks.ago.to_i))
                       .where(in_reply_to_id: nil)
                       .without_distribute_status
                       .where.not(account_id: account_id)
                       .order('RANDOM()')
                       .limit(300)

      redis.zadd(key, statuses.reverse.each_with_index.map { |element, index| [index + 1, element.id.to_s] })

    when SuggestionManager.instance.key('moment', account_id)
      moment_statuses = Status.without_distribute_status
                              .where(post_type: :moment, processing: :done, visibility: :public)
                              .where.not(account_id: account.excluded_from_timeline_account_ids)
                              .without_blocked_page(account_id)
                              .where('backdated_timestamp > ?', Mastodon::Snowflake.id_at(2.weeks.ago.to_i))
                              .left_outer_joins(:page).where('pages.id IS NULL OR (pages.statuses_count > ? AND pages.status = ?)', 5, 'active')
                              .left_outer_joins(:group).where('groups.id IS NULL or (groups.inactivate_reason IS NULL AND groups.status = ?)', 'active')
                              .left_outer_joins(:account).where('accounts.suspended_at IS NULL AND accounts.locked = false')
                              .where.not(id: WatchHistory.where(account_id: account_id).select(:status_id))
                              .where.not(account_id: account_id)
                              .order(id: :desc).limit(limit).select(:id)
      # abort moment_statuses.to_sql
      # abort moment_statuses.count.inspect
      moment_key = SuggestionManager.instance.key(:moment, account_id)
      redis.zadd(moment_key, moment_statuses.reverse.each_with_index.map { |element, index| [index + 1, element.id.to_s] })
    end
  rescue ActiveRecord::RecordNotFound
    true
  end
end
