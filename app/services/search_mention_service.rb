# frozen_string_literal: true

class SearchMentionService < BaseService
  def call(query, account, limit, options = {})
    @query   = query&.strip
    @account = account
    @options = options
    @limit   = limit.to_i
    @offset  = options[:type].blank? ? 0 : options[:offset].to_i
    @resolve = options[:resolve] || false

    default_results.tap do |results|
      next if @limit.zero?
      results[:accounts] = perform_accounts_search! if account_searchable?
      results[:pages]    = perform_pages_search! if page_searchable?
      results[:groups]   = perform_groups_search! if group_searchable?
    end
  end

  private

  def perform_accounts_search!
    AccountSearchService.new.call(
      @query,
      @account,
      limit: @limit,
      resolve: @resolve,
      offset: @offset,
      following: @account.friendships.pluck(:target_account_id)
    )
  end

  def perform_statuses_search!
    StatusSearchService.new.call(
      @query,
      account: @account,
      limit: @limit,
      offset: @offset
    )
  end

  def perform_pages_search!
    PageSearchService.new.call(
      @query,
      @account,
      limit: @limit,
      offset: @offset,
      page_ids: @account.page_likes.pluck(:page_id)
    )
  end

  def perform_groups_search!
    GroupSearchService.new.call(
      @query,
      @account,
      limit: @limit,
      offset: @offset,
      group_ids: @account.group_accounts.pluck(:group_id)
    )
  end

  def default_results
    { accounts: [], pages: [], groups: [] }
  end

  def account_searchable?
    @options[:type].blank? ||  @options[:type].include?('accounts')
  end

  def page_searchable?
    @options[:type].blank? ||  @options[:type].include?('pages')
  end

  def group_searchable?
    @options[:type].blank? || @options[:type].include?('groups')
  end
end
