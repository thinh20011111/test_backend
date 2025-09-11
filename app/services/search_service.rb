# frozen_string_literal: true

class SearchService < BaseService
  def call(query, account, limit, options = {})
    @query   = query&.strip
    @account = account
    @options = options
    @limit   = limit.to_i
    @offset  = options[:type].blank? ? 0 : options[:offset].to_i
    @resolve = options[:resolve] || false
    @status_type = @options[:status_type]
    @page_type = @options[:page_type]
    @page_purpose = @options[:page_purpose]

    results = default_results
    if @query.present? && !@limit.zero?
      if url_query?
        unless url_resource.nil? || @offset.positive? || (@options[:type].present? && url_resource_symbol != @options[:type].to_sym)
          results.merge!(url_resource_results)
        end
      else
        results[:accounts] = perform_accounts_search! if account_searchable?
        results[:statuses] = perform_statuses_search! if full_text_searchable?
        results[:hashtags] = perform_hashtags_search! if hashtag_searchable?
        results[:pages]    = perform_pages_search! if page_searchable?
        results[:groups]   = perform_groups_search! if group_searchable?
        results[:playlists] = perform_playlists_search! if playlist_searchable?
        results[:musics]   = perform_musics_search! if music_searchable?
      end
    end
    results
  end

  private

  def perform_accounts_search!
    AccountSearchService.new.call(
      @query,
      @account,
      limit: @limit,
      resolve: @resolve,
      offset: @offset,
      # moment: @options[:moment]
    )
  end

  def perform_statuses_search!
    StatusSearchService.new.call(
      @query,
      account: @account,
      limit: @limit,
      offset: @offset,
      status_type: @status_type,
      page_id: @options[:page_id],
      sort_by: @options[:sort_by],
      in_group: @options[:in_group],
      created_year: @options[:created_year]
    )
  end

  def perform_hashtags_search!
    TagSearchService.new.call(
      @query,
      limit: @limit,
      offset: @offset,
      exclude_unreviewed: @options[:exclude_unreviewed],
      moment: @options[:moment]
    )
  end

  def perform_pages_search!
    PageSearchService.new.call(
      @query,
      @account,
      limit: @limit,
      offset: @offset,
      page_type: @page_type,
      page_purpose: @page_purpose
      # moment: @options[:moment]
    )
  end

  def perform_groups_search!
    GroupSearchService.new.call(
      @query,
      @account,
      limit: @limit,
      offset: @offset,
      public_group: @options[:public_group],
      your_group: @options[:your_group]
      # moment: @options[:moment]
    )
  end

  def perform_playlists_search!
    PlaylistSearchService.new.call(
      @query,
      @account,
      limit: @limit,
      offset: @offset,
      # moment: @options[:moment]
    )
  end

  def perform_musics_search!
    MusicSearchService.new.call(
      @query,
      @account,
      limit: @limit,
      offset: @offset,
      # moment: @options[:moment]
    )
  end

  def default_results
    { accounts: [], hashtags: [], statuses: [], pages: [], groups: [] }
  end

  def url_query?
    @resolve && /\Ahttps?:\/\//.match?(@query)
  end

  def url_resource_results
    { url_resource_symbol => [url_resource] }
  end

  def url_resource
    @_url_resource ||= ResolveURLService.new.call(@query, on_behalf_of: @account)
  end

  def url_resource_symbol
    url_resource.class.name.downcase.pluralize.to_sym
  end

  def full_text_searchable?
    # return false unless Chewy.enabled?

    statuses_search? && !@account.nil? && !((@query.start_with?('#') || @query.include?('@')) && !@query.include?(' '))
  end

  def account_searchable?
    account_search? && !(@query.start_with?('#') || (@query.include?('@') && @query.include?(' ')))
  end

  def hashtag_searchable?
    hashtag_search? && !@query.include?('@')
  end

  def page_searchable?
    page_search? && !@query.include?('@')
  end

  def group_searchable?
    group_search? && !@query.include?('@')
  end

  def playlist_searchable?
    playlist_search? && !@query.include?('@')
  end

  def music_searchable?
    music_search? && !@query.include?('@')
  end

  def account_search?
    @options[:type].blank? || @options[:type].include?('accounts')
  end

  def hashtag_search?
    @options[:type].blank? || @options[:type].include?('hashtags')
  end

  def statuses_search?
    @options[:type].blank? ||  @options[:type].include?('statuses')
  end

  def page_search?
    @options[:type].blank? ||  @options[:type].include?('pages')
  end

  def group_search?
    @options[:type].blank? || @options[:type].include?('groups')
  end

  def music_search?
    !@options[:type].blank? && @options[:type].include?('musics')
  end

  def playlist_search?
    !@options[:type].blank? && @options[:type].include?('playlists')
  end

end
