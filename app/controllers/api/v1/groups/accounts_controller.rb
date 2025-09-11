# frozen_string_literal: true

class Api::V1::Groups::AccountsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :read, :'read:groups' }, only: [:show]
  before_action -> { doorkeeper_authorize! :write, :'write:groups' }, except: [:show]

  before_action :require_user!
  before_action :set_group

  # after_action :insert_pagination_headers, only: :show

  def index
    authorize @group, :is_member? if @group.is_private
    render json: load_accounts, each_serializer: group_policy.allow_if_is_group_admin_or_moderator? ? REST::GroupAccountForAdminSerializer : REST::GroupAccountSerializer,
           account_relationships: AccountRelationshipsPresenter.new(load_accounts.pluck(:account_id), current_account[:id])
  end

  def show
    @account = Account.find(params[:id])
    monthly_status_counts = @account.statuses.unscoped.kept
                                    .where(group: @group, created_at: 3.months.ago.beginning_of_month...Time.now.utc).merge(Status.unscoped.kept.without_replies)
                                    .merge(Status.unscoped.kept.post_type_account_media).group("TO_CHAR(date_trunc('month', created_at),'DD-MM')").count
    monthly_comment_counts = @account.statuses.unscoped.kept
                                     .where(group: @group, created_at: 3.months.ago.beginning_of_month...Time.now.utc).merge(Status.unscoped.kept.with_replies)
                                     .merge(Status.unscoped.kept.post_type_account_media).group("TO_CHAR(date_trunc('month', created_at),'DD-MM')").count

    monthly_favorite_counts = @account.favourites.where(status_id: @group.statuses.where(created_at: 3.months.ago.beginning_of_month...Time.now.utc).select(:id), created_at: 3.months.ago.beginning_of_month...Time.now.utc)
                                      .group("TO_CHAR(date_trunc('month', created_at),'DD-MM')").count

    @account.statuses.where(group: @group).merge(Status.without_replies).merge(Status.post_type_account_media)

    @group_account = @group.group_accounts.find_by(account_id: params[:id])
    render json: @group_account, serializer: REST::GroupAccountSerializer,
           account_relationships: AccountRelationshipsPresenter.new([@account.id], current_account[:id]),
           statistics: {
             status_count: monthly_status_counts,
            comment_count: monthly_comment_counts,
            favorite_count: monthly_favorite_counts,
           }
  end

  def statuses
    authorize @group, :is_member?
    @account = Account.find(params[:id])
    @statuses = @account.statuses.without_hidden.where(group: @group).merge(Status.without_replies).merge(Status.post_type_account_media)
                        .reorder(created_at: :desc).paginate_by_max_id(limit_param(DEFAULT_STATUSES_LIMIT),
                                                                       params[:max_id],
                                                                       params[:since_id])
    render json: @statuses, earch_serializer: REST::GroupAccountSerializer,
           status_relationships: StatusRelationshipsPresenter.new(@statuses.pluck(:id) + @statuses.pluck(:reblog_of_id).compact, current_account[:id])
  end

  def friends
    render json: load_friend_accounts, each_serializer: group_policy.allow_if_is_group_admin_or_moderator? ? REST::GroupAccountForAdminSerializer : REST::GroupAccountSerializer
  end

  def create
    authorize @group, :join?
    group_count = GroupAccount.where(account_id: current_account.id).count(:group_id)
    if group_count >= 5000
      raise Mastodon::ValidationError, 'Tài khoản của bạn đã đạt tối đa số lượng 5000 nhóm có thể tham gia.'
    end
    if @group.is_private
      @group_join_request = @group.group_join_requests.where(account: current_account, status: :pending).first_or_initialize
      unless @group_join_request.persisted?
        @group_join_request.save!
        unless create_params[:answers].nil?
          create_params[:answers].each do |answer|
            GroupMemberAnswer.create!(answer.merge(account: current_account))
          end
        end

        GroupActivityLog.create!(account: @current_account, description: "[#{current_user.account_id}] đã gửi yêu cầu tham gia nhóm.",
                                 group: @group, payload: params, url: request.original_url, activity_type: 'membership')

        # LocalNotificationWorker.push_bulk(@group.group_accounts.where(role: [:admin, :moderator])) do |group_account|
        #   [group_account.account_id, @group_join_request.id, @group_join_request.class.name, :group_join_request]
        # end
        @group.group_accounts.where(role: [:admin, :moderator]).all.find_each do |group_account|
          LocalNotificationProducer.call({ receiver_account_id: group_account.account_id, activity_id: @group_join_request.id, activity_class_name: @group_join_request.class.name, type: :group_join_request })
        end
      end

    else
      @group.group_accounts.create!({ account: current_account, role: 'member', follow: true })
      EntityProducer.call({ account: current_account.id, entity_id: @group.id, entity_type: 'group', action: 'join' }) if @group.push_gorse?
    end
    GroupInvitation.where(role: 'member', group: @group, target_account: current_account, status: :pending).destroy_all
    SuggestionManager.instance.unpush_from_suggestion(current_account, @group, 'group')
    EntityProducer.call({ account: current_account.id, entity_id: @group.id, entity_type: 'group', action: 'read' }) if @group.push_gorse?
    render json: @group, serializer: REST::GroupRelationshipSerializer, relationships: relationships
    # end
  end

  def update
    authorize @group, :update_account?
    @account = @group.accounts.find(params[:account_id])
    @group_account = GroupAccount.where(group: @group, account: @account).first
    initial_role = @group_account[:role]
    if initial_role.nil?
      initial_role = 'member'
    end
    @group_account.update(group_account_params)
    if params[:role] && initial_role != params[:role]
      if params[:role].empty?
        params[:role] = 'member'
      end
      GroupActivityLog.create!(account: @current_account, description: "[#{current_user.account_id}] cập nhật [#{params[:account_id]}]  quyền từ #{initial_role} thành #{params[:role]}.",
                               group: @group, payload: params, url: request.original_url, activity_type: 'membership', partner_id: params[:account_id])
    end

    render_empty_success
  end

  def destroy
    @account = Account.find(params[:id])
    authorize @group, :leave?
    GroupAccount.where(group: @group, account_id: @account.id).destroy_all
    GroupInvitation.where(group: @group, target_account_id: @account.id).destroy_all
    GroupMemberAnswer.where(account_id: @account.id, question_id: @group.group_member_questions.pluck(:id)).destroy_all

    render json: @group, serializer: REST::GroupRelationshipSerializer, relationships: relationships
  end

  def remove_admin
    authorize @group, :update_account?
    @account = Account.find(params[:id])
    @group_account = GroupAccount.find_by!(group: @group, account: @account)
    if %w(admin moderator).include?(@group_account[:role])
      count_admin = GroupAccount.where(group: @group, role: [:admin, :moderator]).count
      if count_admin < 2
        render json: { message: 'Phải có tối thiểu một quản trị viên trên Nhóm này', error: true }, status: 403
      else
        @group_account.update(role: :member)
        @group_invitations = GroupInvitation.where(group: @group, target_account: @account, role: %w(admin moderator), status: :approved).first
        @group_invitations&.destroy!

        GroupActivityLog.create!(account: @current_account, description: "[#{current_user.account_id}] hủy quyền quản trị của [#{@account.display_name}].",
                                 group: @group, payload: [], url: request.original_url, activity_type: 'settings', partner_id: params[:account_id])
        render_empty_success
      end

    end
  end

  private

  def relationships
    GroupRelationshipsPresenter.new([@group.id], current_user.account_id)
  end

  def set_group
    @group = Group.find(params[:group_id])
  end

  def load_accounts
    group_query = @group.group_accounts
    unless @group.group_accounts.where(account_id: current_account.id, role: :admin).exists?
      group_query = @group.group_accounts.where.not(account_id: current_account.excluded_from_timeline_account_ids)
    end
    if params[:role]
      group_query = group_query.where(role: params[:role])
    end
    if params[:exclude_friend]
      group_query = group_query.where.not(account: current_account.friendships.select(:account_id)).where.not(account: current_account)
    end

    if params[:include_friend]
      group_query = @group.group_accounts.where(account: current_account.friendships.select(:account_id))
    end
    includes = [account: [avatar_media: [:frame]]]

    if group_policy.allow_if_is_group_admin_or_moderator?
      includes << [added_by: [avatar_media: [:frame]]]
    end
    group_query = group_query.includes(includes)
    group_query.paginate_by_max_id(limit_param(DEFAULT_ACCOUNTS_LIMIT), params[:max_id], params[:since_id], :account_id)
  end

  def load_friend_accounts
    group_query = @group.group_accounts.includes(:friendships).where(friendships: { target_account: current_account })
    group_query.paginate_by_max_id(limit_param(DEFAULT_ACCOUNTS_LIMIT), params[:max_id], params[:since_id], :account_id)
  end

  def insert_pagination_headers
    set_pagination_headers(next_path, prev_path)
  end

  def next_path
    return if unlimited?

    if records_continue?
      api_v1_group_accounts_url pagination_params(max_id: pagination_max_id)
    end
  end

  def prev_path
    return if unlimited?

    unless @accounts.empty?
      api_v1_group_accounts_url pagination_params(since_id: pagination_since_id)
    end
  end

  def pagination_max_id
    @accounts.last.id
  end

  def pagination_since_id
    @accounts.first.id
  end

  def records_continue?
    @accounts.size == limit_param(DEFAULT_ACCOUNTS_LIMIT)
  end

  def pagination_params(core_params)
    params.slice(:limit).permit(:limit).merge(core_params)
  end

  def unlimited?
    params[:limit] == '0'
  end

  def group_account_params
    params.permit(:role, :write_permissions, :requires_post_approval)
  end

  def create_params
    params.permit(answers: [
                    :question_id,
                    answer: [],
                  ])
  end

  def group_policy
    @client_policy ||= GroupPolicy.new(current_account, @group)
  end
end
