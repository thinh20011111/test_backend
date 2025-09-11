# frozen_string_literal: true

class Api::V1::Accounts::StatusesController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:statuses' }
  before_action :set_account

  after_action :insert_pagination_headers, unless: -> { truthy_param?(:pinned) }, only: [:index]

  def index
    @statuses = load_statuses

    list_mentions = Mention.where(status_id: @statuses.pluck(:id) + @statuses.pluck(:reblog_of_id).compact).distinct.pluck(:account_id) # for check block in future hidden tag
    list_tags = StatusTag.where(status_id: @statuses.pluck(:id) + @statuses.pluck(:reblog_of_id).compact, entity_type: 'Account').distinct.pluck(:entity_id) # for check block in future hidden tag

    reblog_of_ids = @statuses.pluck(:reblog_of_id).compact.uniq
    list_reblog = reblog_of_ids.present? ? Status.where(id: reblog_of_ids).pluck(:account_id) : []

    render json: @statuses, each_serializer: REST::StatusSerializer,
           group_relationships: GroupRelationshipsPresenter.new(@statuses.pluck(:shared_group_id), current_account.id),
           page_relationships: PageRelationshipsPresenter.new(@statuses.pluck(:shared_page_id).compact + @statuses.pluck(:share_status_page_id).compact, current_account.id),
           event_relationships: EventRelationshipsPresenter.new(@statuses.pluck(:shared_event_id).compact, current_account.id),
           project_relationships: ProjectRelationshipsPresenter.new(@statuses.pluck(:shared_project_id), current_account.id),
           recruit_relationships: RecruitRelationshipsPresenter.new(@statuses.pluck(:shared_recruit_id), current_account.id),
           product_relationships: ProductRelationshipsPresenter.new(@statuses.pluck(:shared_product_id), current_account.id),
           status_relationships: StatusRelationshipsPresenter.new(@statuses.pluck(:id) + @statuses.pluck(:reblog_of_id).compact, current_account.id),
           music_relationships: MusicRelationshipsPresenter.new(@statuses.pluck(:shared_music_id).compact, current_account.id),
           account_relationships: AccountRelationshipsPresenter.new(list_mentions.to_a + list_tags.to_a + @statuses.pluck(:share_status_account_id) + list_reblog.to_a, current_account.id)
  end

  def search
    search_results = Search.new({ statuses: result_status_search, accounts: [], hashtags: [], pages: [], groups: [] })

    render json: search_results, serializer: REST::SearchSerializer, type: %w(statuses),
           status_relationships: StatusRelationshipsPresenter.new(result_status_search.pluck(:id) + result_status_search.pluck(:reblog_of_id).compact, current_account[:id])
  end

  def life_event
    if params[:life_event]
      @life_event_category = LifeEventCategory.where(id: params[:life_event]).or(LifeEventCategory.where(code: params[:life_event])).first
      category_ids = [@life_event_category[:id]] + @life_event_category.children.pluck(:id)
    else
      category_ids = LifeEventCategory.pluck(:id)
    end
    @statuses = Status.unscoped.kept.joins(:life_event).where(account: @account, life_event: { life_event_category_id: category_ids })
                      .permitted_for(@account, current_account).order('life_event.start_date desc').group('life_event.start_date', :id).page(params[:page]).per(limit_param(10))
    render json: @statuses, each_serializer: REST::StatusSerializer, relationships: StatusRelationshipsPresenter.new(@statuses, current_user&.account_id)
  end

  def mentions_statuses
    status_tags = StatusTag.where(entity_id: current_account.id, mentions_status: 'pending').limit(limit_param(DEFAULT_STATUSES_LIMIT)).order(status_id: :desc)
    mentions = Mention.where(account_id: current_account.id, mentions_status: 'pending').limit(limit_param(DEFAULT_STATUSES_LIMIT)).order(status_id: :desc)
    if params[:max_id]
      status_tags = status_tags.where('status_id < ?', params[:max_id])
      mentions = mentions.where('status_id < ?', params[:max_id])
    end
    status_tag_ids = status_tags.pluck(:status_id)
    mention_ids = mentions.pluck(:status_id)
    load_statuses = Status.where(id: status_tag_ids + mention_ids)
                          .where.not(visibility: :private)
    @mentions_statuses = cache_collection_paginated_by_id(load_statuses,
                                                          Status,
                                                          limit_param(DEFAULT_STATUSES_LIMIT),
                                                          params_slice(:max_id, :since_id, :min_id, :offset))
    list_mentions = Mention.where(status_id: @mentions_statuses.pluck(:id)).distinct.pluck(:account_id)
    list_tags = StatusTag.where(status_id: @mentions_statuses.pluck(:id), entity_type: 'Account').distinct.pluck(:entity_id)
    render json: @mentions_statuses, each_serializer: REST::StatusSerializer,
           status_relationships: StatusRelationshipsPresenter.new(@mentions_statuses, current_user&.account_id),
           page_relationships: PageRelationshipsPresenter.new(@mentions_statuses.pluck(:page_id).compact + @mentions_statuses.pluck(:shared_page_id).compact + @mentions_statuses.pluck(:share_status_page_id).compact, current_account.id),
           account_relationships: AccountRelationshipsPresenter.new((list_mentions.to_a + list_tags.to_a + @mentions_statuses.pluck(:account_id)).compact, current_user&.account_id)
  end

  def update_mentions_statuses
    mentions = if Mention.where(account_id: current_account.id, status_id: params[:statuse_id]).exists?
                 Mention.where(account_id: current_account.id, status_id: params[:statuse_id])
               else
                 StatusTag.where(entity_id: current_account.id, status_id: params[:statuse_id])
               end
    mentions.update(mentions_status: params[:mentions_status])
    Status.where(id: mentions.select(:status_id)).update_all(updated_at: Time.zone.now)
    render_empty_success
  end

  private

  def set_account
    @account = Account.find(params[:account_id])

    raise ActiveRecord::RecordNotFound if @account.blocking?(current_account) || current_account.blocking?(@account)
  end

  def load_statuses
    @account.suspended? || @account.locked? ? [] : cached_account_statuses
  end

  def cached_account_statuses
    statuses = truthy_param?(:pinned) ? pinned_scope : permitted_account_statuses

    statuses.merge!(only_media_scope)      if truthy_param?(:only_media)
    statuses.merge!(no_replies_scope)      if truthy_param?(:exclude_replies)
    statuses.merge!(no_reblogs_scope)      if truthy_param?(:exclude_reblogs)
    statuses.merge!(hashtag_scope)         if params[:tagged].present?

    if truthy_param?(:post_type_moment)
      statuses.merge!(with_post_type_moment)
    else
      statuses.merge!(post_type_distribute_feed)
    end
    statuses.merge!(no_post_in_group_or_page_or_event)
    # statuses.merge!(backdated)
    statuses.merge!(without_pending_process_scope)
    statuses.merge!(without_bad_status_scope)

    statuses = statuses.where.not(id: StatusPin.where(account_id: current_account.id).pluck(:status_id))

    # statuses = statuses.reorder(backdated_timestamp: :desc)
    if params[:max_id].present?
      statuses = statuses.where(Status.arel_table[:id].lt(params[:max_id]))
    end
    status_ids = statuses.order(id: :desc).limit(limit_param(DEFAULT_STATUSES_LIMIT)).pluck(:id)
    last_status_id = status_ids.last || nil
    unless status_from_mentions(last_status_id).empty?
      statuses = Status.where(id: status_ids + status_from_mentions(last_status_id))
    end

    cache_collection_paginated_by_id(
      statuses,
      Status,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id)
    )
  end

  def status_from_mentions(min_status_id)
    status_ids = []
    mention_scope = @account.mentions.includes(:status).where.not(status: { visibility: :private }).select(:status_id).order(status_id: :desc).limit(limit_param(DEFAULT_STATUSES_LIMIT))
    if @account.account_setting&.review_tag_on_profile
      mention_scope = mention_scope.where(mentions_status: :approved)
    end
    status_tag_scope = StatusTag.includes(:status).where.not(status: { target_account_id: nil }).where.not(status: { visibility: :private }).where(entity_id: @account.id, mentions_status: :approved).order(status_id: :desc).limit(limit_param(DEFAULT_STATUSES_LIMIT))
    status_tag_scope = status_tag_scope.where('status_id > ?', min_status_id) if min_status_id.present?

    if params[:max_id].present?
      mention_scope = mention_scope.where('mentions.status_id < ?', params[:max_id])
      status_tag_scope += status_tag_scope.where('status_tags.status_id < ?', params[:max_id])
    end

    if current_account.id == @account.id || (@account.account_setting&.allow_tagging == 'friend' && @account.friends?(current_account.id))
      status_ids += status_tag_scope.pluck(:status_id) + mention_scope.pluck(:status_id)
    elsif @account.account_setting&.allow_tagging == 'friend_of_friend'
      account_relationships = AccountRelationshipsPresenter.new([@account.id], current_account.id)
      mutual_friend_count = account_relationships.mutual_friend_count[current_account.id] || 0
      if mutual_friend_count.positive? || @account.friends?(current_account.id)
        status_ids += mention_scope.pluck(:status_id)
      end
    end
    status_ids
  end

  def permitted_account_statuses
    scope = Status.without_hidden.kept.where(target_account: @account)

    if current_account.id == @account.id || @account.account_setting&.allow_view_status == 'public' || (@account.account_setting&.allow_view_status == 'friend' && current_account.friends?(@account))
      scope = scope.without_blocked_account(@account)
    end

    scope.permitted_for(@account, current_account)
  end

  def only_media_scope
    Status.joins(:media_attachments).merge(@account.media_attachments.reorder(nil)).group(:id)
  end

  def pinned_scope
    return Status.none if @account.blocking?(current_account)

    @account.pinned_statuses
  end

  def no_replies_scope
    Status.without_replies
  end

  def no_reblogs_scope
    Status.without_reblogs
  end

  def post_type_distribute_feed
    Status.post_type_distribute_feed
  end

  def without_pending_process_scope
    Status.without_pending_process
  end

  def without_bad_status_scope
    Status.without_bad_status
  end

  def no_post_in_group_or_page_or_event
    Status.no_post_in_group_or_page_or_event
  end

  def hashtag_scope
    tag = Tag.find_normalized(params[:tagged])

    if tag
      Status.tagged_with(tag.id)
    else
      Status.none
    end
  end

  def with_post_type_moment
    Status.with_post_type_moment
  end

  def pagination_params(core_params)
    params.slice(:limit, :only_media, :exclude_replies).permit(:limit, :only_media, :exclude_replies).merge(core_params)
  end

  def insert_pagination_headers
    set_pagination_headers(next_path, prev_path)
  end

  def next_path
    if records_continue?
      api_v1_account_statuses_url pagination_params(max_id: pagination_max_id)
    end
  end

  def prev_path
    unless @statuses.empty?
      api_v1_account_statuses_url pagination_params(min_id: pagination_since_id)
    end
  end

  def records_continue?
    @statuses.size == limit_param(DEFAULT_STATUSES_LIMIT)
  end

  def pagination_max_id
    @statuses.last.id
  end

  def pagination_since_id
    @statuses.first.id
  end

  def result_status_search
    return [] if params[:q].nil?
    visibility = [:public]
    if current_account.id == @account.id
      visibility << :friend
      visibility << :private
    elsif current_account.friends?(@account)
      visibility << :friend
    end

    StatusSearchService.new.call(
      params[:q]&.strip,
      account: current_account,
      limit:  limit_param(DEFAULT_STATUSES_LIMIT),
      offset: params[:offset],
      min_id: params[:start_time] ? Mastodon::Snowflake.id_at(DateTime.parse(params[:start_time]).to_i) : nil,
      max_id: params[:end_time] ? Mastodon::Snowflake.id_at(DateTime.parse(params[:end_time]).to_i) : nil,
      searchable_by: @account.id,
      visibility: visibility,
      created_year: params[:created_year]
    )
  end

  def backdated
    Status.backdated
  end
end
