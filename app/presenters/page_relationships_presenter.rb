# frozen_string_literal: true

class PageRelationshipsPresenter
  attr_reader :following_page, :like_page, :owner_page, :admin_page, :moderator_page, :editor_page, :block_page, :page_block

  def initialize(page_ids, current_account_id, **options)
    if page_ids.empty?
      @following_page = {}
      @like_page = {}
      @owner_page = {}
      @admin_page = {}
      @moderator_page = {}
      @editor_page = {}
      @block_page = {}
      @page_block = {}
      return
    end
    @page_ids = page_ids.map { |a| a.is_a?(Page) ? a.id : a.to_i }
    @current_account_id = current_account_id

    @following_page = cached[:following_page].merge(Page.following_page(@uncached_page_ids, @current_account_id))
    @like_page = cached[:like_page].merge(Page.like_page(@uncached_page_ids, @current_account_id))
    @owner_page = cached[:owner_page].merge(Page.owner_page(@uncached_page_ids, @current_account_id))
    @admin_page = cached[:admin_page].merge(Page.admin_page(@uncached_page_ids, @current_account_id))
    @moderator_page = cached[:moderator_page].merge(Page.moderator_page(@uncached_page_ids, @current_account_id))
    @editor_page = cached[:editor_page].merge(Page.editor_page(@uncached_page_ids, @current_account_id))
    @block_page = cached[:block_page].merge(Page.block_page(@uncached_page_ids, @current_account_id))
    @page_block = cached[:page_block].merge(Page.page_block(@uncached_page_ids, @current_account_id))
    cache_uncached!

    @following_page.merge!(options[:following_page] || {})
    @like_page.merge!(options[:like_page] || {})
    @owner_page.merge!(options[:owner_page] || {})
    @admin_page.merge!(options[:admin_page] || {})
    @moderator_page.merge!(options[:moderator_page] || {})
    @editor_page.merge!(options[:editor_page] || {})
    @block_page.merge!(options[:block_page] || {})
    @page_block.merge!(options[:page_block] || {})
  end

  private

  def cached
    return @cached if defined?(@cached)

    @cached = {
      following_page: {},
      like_page: {},
      owner_page: {},
      admin_page: {},
      moderator_page: {},
      editor_page: {},
      block_page: {},
      page_block: {},
    }

    @uncached_page_ids = []

    @page_ids.each do |page_id|
      maps_for_account = Rails.cache.read("page_relationship:#{@current_account_id}:#{page_id}")
      if maps_for_account.is_a?(Hash)
        @cached.deep_merge!(maps_for_account)
      else
        @uncached_page_ids << page_id
      end
    end

    @cached
  end

  def cache_uncached!
    @uncached_page_ids.each do |page_id|
      maps_for_page = {
        following_page: { page_id => following_page[page_id] },
        like_page: { page_id => like_page[page_id] },
        owner_page: { page_id => owner_page[page_id] },
        admin_page: { page_id => admin_page[page_id] },
        moderator_page: { page_id => moderator_page[page_id] },
        editor_page: { page_id => editor_page[page_id] },
        block_page: { page_id => block_page[page_id] },
        page_block: { page_id => page_block[page_id] },
      }
      Rails.cache.write("page_relationship:#{@current_account_id}:#{page_id}", maps_for_page, expires_in: 1.day)
    end
  end
end
