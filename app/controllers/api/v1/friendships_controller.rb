# frozen_string_literal: true

class Api::V1::FriendshipsController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:accounts' }
  include Redisable
  include Cacheable

  def show
    current_accounts = cache_collection_paginated_by_id(
      load_accounts,
      Account,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id)
    )

    render json: current_accounts, adapter: :json, each_serializer: REST::Lightweight::AccountSerializer,
           root: 'data', meta: { total: load_accounts.count }
  end

  def mutual_friend
    accounts = load_mutual_friend.paginate_by_max_id(
      limit_param(10),
      params[:max_id],
      params[:since_id]
    )
    render json: accounts, each_serializer: REST::Lightweight::AccountSerializer
  end

  def friend_suggestions
    result = result_status_search
    accounts = cache_collection_post result, Account, nil, 'user', current_account.id
    if accounts.empty?
      result = result_status_search
      accounts = cache_collection_post result, Account, nil, 'user', current_account.id
    end
    render json: accounts, each_serializer: REST::Lightweight::AccountSerializer,
           account_relationships: AccountRelationshipsPresenter.new(result, current_account.id)
  end
  
  def remove_friendship_suggestions
    @target_account = Account.find_by!(id: params[:account_id])
    UnFriendSuggestion.where(account_id: current_account.id, target_account_id: @target_account.id).first_or_create!
    render_empty_success
  end

  def check_friends
    @target_accounts = Account.where(id: params[:target_account_ids])
    @target_accounts.each do |target_account|
      raise ActiveRecord::RecordNotFound if target_account.nil? || target_account.id == current_account.id || target_account.suspended?
      raise Mastodon::ValidationError, 'Tài khoản không phải là bạn bè của bạn.' unless current_account.friends?(target_account)
    end
    render_empty_success
  end

  private

  def load_accounts
    return [] if hide_results?
    scope = default_accounts
    interaction_ids = redis.zrevrange("interactions:#{current_account.id}", 0, 40).map(&:to_i)
    scope = scope.order_by_ids(interaction_ids, Account) unless interaction_ids.empty?
    scope = scope.search_by_name(params[:keyword]) if params[:keyword]
    scope = scope.includes(:account_setting).where(account_setting: {allow_post_status: :friend}) if truthy_param?(:with_create_post)

    if params[:excluded_page]
      @page = Page.find(params[:excluded_page])
      scope = scope.where.not(id: @page.page_likes.select(:account_id))
      scope = scope.where.not(id: @page.page_accounts.select(:account_id))
      scope = scope.where.not(id: @page.page_invitation_follows.where(status: [:pending, :approved]).select(:target_account_id))
      scope = scope.where.not(id: @page.page_invitations.where(status: [:pending, :approved]).select(:target_account_id))

    end

    if params[:excluded_group]
      @group = Group.find(params[:excluded_group])
      scope = scope.excluded_group_account(@group)
    end

    if params[:excluded_invitation_group]
      @group = Group.find(params[:excluded_invitation_group])
      scope = scope.excluded_group_invitation(@group)
    end

    if params[:included_invitation_group]
      @group = Group.find(params[:included_invitation_group])
      scope = scope.merge(included_invitation_group_scope(@group))
    end

    if params[:included_group]
      @group = Group.find(params[:included_group])
      scope = scope.merge(included_group_account_scope(@group))
    end

    if params[:included_invitation_follow_page]
      @page = Page.find(params[:included_invitation_follow_page])
      scope = scope.merge(included_invitation_follow_page_scope(@page))
    end

    if params[:excluded_invitation_page]
      @page = Page.find(params[:excluded_invitation_page])
      scope = scope.merge(excluded_invitation_page_scope(@page))
    end

    if params[:excluded_invitation_event]
      @event = Event.find(params[:excluded_invitation_event])
      scope = scope.merge(excluded_invitation_event_scope(@event))
    end

    if params[:included_invitation_event]
      @event = Event.find(params[:included_invitation_event])
      scope = scope.merge(included_invitation_event_scope(@event))
    end

    if params[:excluded_invitation_project]
      @project = Project.find(params[:excluded_invitation_project])
      scope = scope.merge(excluded_invitation_project_scope(@project)).where.not(id: @project.account_id)
    end

    if params[:included_invitation_project]
      @project = Project.find(params[:included_invitation_project])
      scope = scope.merge(included_invitation_project_scope(@project))
    end

    if params[:excluded_invitation_recruit]
      @recruit = Recruit.find(params[:excluded_invitation_recruit])
      scope = scope.merge(excluded_invitation_recruit_scope(@recruit))
    end

    if params[:included_invitation_recruit]
      @recruit = Recruit.find(params[:included_invitation_recruit])
      scope = scope.merge(included_invitation_recruit_scope(@recruit))
    end

    if params[:excluded_invitation_course]
      url = URI.parse("#{ENV['END_POINT_MARKETPLACE']}/api/v1/courses/#{params[:excluded_invitation_course]}/excluded_invitation_course")
      token = doorkeeper_token.token
      response = HTTP.headers('Authorization' => 'Bearer ' + token).get(url)
      response_body = JSON.parse(response.body)
      scope = scope.where.not(id: response_body)
    end

    if params[:included_invitation_course]
      url = URI.parse("#{ENV['END_POINT_MARKETPLACE']}/api/v1/courses/#{params[:included_invitation_course]}/included_invitation_course")
      token = doorkeeper_token.token
      response = HTTP.headers('Authorization' => 'Bearer ' + token).get(url)
      response_body = JSON.parse(response.body)
      scope = scope.where(id: response_body)
    end

    if params[:excluded_invitation_product]
      url = URI.parse("#{ENV['END_POINT_MARKETPLACE']}/api/v1/products/#{params[:excluded_invitation_product]}/excluded_invitation_product")
      token = doorkeeper_token.token
      response = HTTP.headers('Authorization' => 'Bearer ' + token).get(url)
      response_body = JSON.parse(response.body)
      scope = scope.where.not(id: response_body)
    end

    if params[:included_invitation_product]
      url = URI.parse("#{ENV['END_POINT_MARKETPLACE']}/api/v1/products/#{params[:included_invitation_product]}/included_invitation_product")
      token = doorkeeper_token.token
      response = HTTP.headers('Authorization' => 'Bearer ' + token).get(url)
      response_body = JSON.parse(response.body)
      scope = scope.where(id: response_body)
    end

    if params[:excluded_invitation_member_group]
      @group = Group.find(params[:excluded_invitation_member_group])
      scope = scope.where(id: @group.group_accounts.select(:account_id))
      if params[:entity_type] == 'Page'
        @page = Page.find(params[:entity_id])
        scope = scope.where.not(id: @page.page_invitation_follows.where(status: [:pending, :approved]).select(:target_account_id))
      elsif params[:entity_type] == 'Event'
        @event = Event.find(params[:entity_id])
        scope = scope.where.not(id: @event.event_invitations.where(status: [:pending, :approved]).select(:target_account_id))
      elsif params[:entity_type] == 'Project'
        @project = Project.find(params[:entity_id])
        scope = scope.where.not(id: @project.project_invitations.where(status: [:pending, :approved]).select(:target_account_id))
      elsif params[:entity_type] == 'Recruit'
        @recruit = Recruit.find(params[:entity_id])
        scope = scope.where.not(id: @recruit.recruit_invitations.where(status: [:pending, :approved]).select(:target_account_id))
      elsif params[:entity_type] == 'Course'
        @course = Course.find(params[:entity_id])
        scope = scope.merge(Account.where.not(id: @course.course_invitations.where(status: [:pending, :approved]).select(:target_account_id)))
      elsif params[:entity_type] == 'Product'
        @product = Product.find(params[:entity_id])
        scope = scope.merge(Account.where.not(id: @product.product_invitations.where(status: [:pending, :approved]).select(:target_account_id)))
      end
    end

    if params[:included_invitation_member_group]
      @group = Group.find(params[:included_invitation_member_group])
      scope = scope.where(id: @group.group_accounts.select(:account_id))
      if params[:entity_type] == 'Page'
        @page = Page.find(params[:entity_id])
        scope = scope.where(id: @page.page_invitation_follows.where(status: :pending).select(:target_account_id))
      elsif params[:entity_type] == 'Event'
        @event = Event.find(params[:entity_id])
        scope = scope.where(id: @event.event_invitations.where(status: :pending).select(:target_account_id))
      elsif params[:entity_type] == 'Project'
        @project = Project.find(params[:entity_id])
        scope = scope.where(id: @project.project_invitations.where(status: :pending).select(:target_account_id))
      elsif params[:entity_type] == 'Recruit'
        @recruit = Recruit.find(params[:entity_id])
        scope = scope.where(id: @recruit.recruit_invitations.where(status: :pending).select(:target_account_id))
      elsif params[:entity_type] == 'Course'
        @course = Course.find(params[:entity_id])
        scope = scope.where(id: @course.course_invitations.where(status: :pending).select(:target_account_id))
      elsif params[:entity_type] == 'Product'
        @product = Product.find(params[:entity_id])
        scope = scope.where(id: @product.product_invitations.where(status: :pending).select(:target_account_id))
      end
    end

    scope.merge(paginated_friendships)
  end

  def excluded_page_like_scope(page)
    Account.excluded_page_like(page)
  end

  def excluded_invitation_follow_page_scope(page)
    Account.excluded_invitation_follow_page(page)
  end

  def excluded_page_account_scope(page)
    Account.excluded_page_account(page)
  end

  def excluded_group_account_scope(group)
    Account.excluded_group_account(group)
  end

  def excluded_group_invitation_scope(group)
    Account.excluded_group_invitation(group)
  end

  def included_group_account_scope(group)
    Account.included_group_account(group)
  end

  def included_invitation_follow_page_scope(page)
    Account.included_invitation_follow_page(page)
  end

  def included_invitation_group_scope(group)
    Account.included_invitation_group(group)
  end

  def excluded_invitation_page_scope(page)
    Account.excluded_invitation_page(page)
  end

  def excluded_invitation_event_scope(event)
    Account.excluded_invitation_event(event)
  end

  def included_invitation_event_scope(event)
    Account.included_invitation_event(event)
  end

  def excluded_invitation_project_scope(project)
    Account.excluded_invitation_project(project)
  end

  def included_invitation_project_scope(project)
    Account.included_invitation_project(project)
  end

  def excluded_invitation_recruit_scope(recruit)
    Account.excluded_invitation_recruit(recruit)
  end

  def included_invitation_recruit_scope(recruit)
    Account.included_invitation_recruit(recruit)
  end

  def excluded_invitation_course_scope(course)
    Account.excluded_invitation_course(course)
  end

  def included_invitation_course_scope(course)
    Account.included_invitation_course(course)
  end

  def excluded_invitation_product_scope(product)
    Account.excluded_invitation_product(product)
  end

  def included_invitation_product_scope(product)
    Account.included_invitation_product(product)
  end

  def hide_results?
    current_account.suspended? || (current_account.hides_following? && current_account&.id != current_account.id) || (current_account && current_account.blocking?(current_account))
  end

  def default_accounts
    Account.without_suspended.includes(:friendships, :account_stat).references(:friendships).where.not(id: current_account[:id])
  end

  def paginated_friendships
    Friendship.where(account: current_account)
  end

  def load_mutual_friend
    Account.includes(:friendships, :account_stat).where(id: Friendship.where(account_id: current_account[:id])
    .where(target_account_id: Friendship.where(account_id: params[:id]).select(:account_id)).select(:account_id))
           .reorder(:created_at)
  end

  def result_status_search
    UserSuggestion.new(current_account).get(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      params[:min_id],
      params[:offset]
    )
  end
end
