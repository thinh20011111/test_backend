# frozen_string_literal: true

class Api::V1::Groups::RequestsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :read, :'read:groups' }, only: [:show]
  before_action -> { doorkeeper_authorize! :write, :'write:groups' }, except: [:show]

  before_action :require_user!
  before_action :set_group

  # after_action :insert_pagination_headers, only: :show

  def show
    authorize @group, :is_group_admin_or_moderator_and_active?
    @requests = load_group_requests

    account_ids = @group.group_join_requests.where(status: :pending).pluck(:account_id)
    question_ids = @group.group_member_questions.pluck(:id)

    # Preload toàn bộ answers cho các group_join_request liên quan
    all_answers = GroupMemberAnswer
                  .where(question_id: question_ids, account_id: account_ids)
                  .group_by { |a| [a.question_id, a.account_id] }

    render json: @requests, each_serializer: REST::GroupRequestSerializer,
           account_relationships: AccountRelationshipsPresenter.new(@requests.pluck(:account_id), current_account.id),
           answers_map: all_answers
  end

  def respond_to_request
    authorize @group, :allow_if_is_group_admin_or_moderator?

    if params[:type] == 'rejected'
      GroupJoinRequest.where(group: @group, account_id: params[:account_id], status: :pending).update(status: params[:type])
      render json: @group, serializer: REST::GroupRelationshipSerializer, relationships: GroupRelationshipsPresenter.new([@group[:id]], current_user.account_id)
    elsif params[:type] == 'approved'
      @group_join_request = GroupJoinRequest.where(group: @group, account_id: params[:account_id], status: :pending).first
      GroupJoinRequest.where(group: @group, account_id: params[:account_id], status: :pending).update(status: params[:type])
      GroupAccount.create(group: @group, account_id: params[:account_id], role: 'member')
      EntityProducer.call({ account: params[:account_id], entity_id: @group[:id], entity_type: 'group', action: 'join' }) if @group.push_gorse?
      GroupActivityLog.create!(account: @current_account, description: "[#{current_user.account_id}] đã chấp nhận yêu cầu tham gia nhóm của [#{params[:account_id]}].",
                               group: @group, payload: params, url: request.original_url, activity_type: 'membership', partner_id: params[:account_id])
      recipient = @group_join_request.account
      @group_join_request.account = current_account
      NotifyService.new.call(recipient, :approved_group_join_request, @group_join_request)

      render json: @group, serializer: REST::GroupRelationshipSerializer, relationships: GroupRelationshipsPresenter.new([@group[:id]], current_user.account_id)
    else
      render json: { message: 'error', error: true }, status: 422
    end
  end

  private

  def set_group
    @group = Group.find(params[:group_id])
  end

  def load_group_requests
    if unlimited?
      query = @group.group_join_requests.where(status: :pending).includes(:account).all
    else
      query = @group.group_join_requests.where(status: :pending).includes(:account)
      if params[:start_date]
        query = query.where('group_join_requests.created_at > ?', params[:start_date])
      end
      if params[:end_date]
        query = query.where('group_join_requests.created_at < ?', params[:end_date])
      end
      if params[:start_date_join]
        query = query.includes(:account).where('group_join_requests.created_at > ?', params[:start_date_join])
      end
      if params[:end_date_join]
        query = query.includes(:account).where('group_join_requests.created_at < ?', params[:end_date_join])
      end
      if params[:gender]
        gender = params[:gender] == 'other' ? ['other', nil] : params[:gender]
        query = query.includes(:account).where(accounts: { gender: gender })
      end
      if params[:avatar_media]
        query = if truthy_param?(:avatar_media)
                  query.where.not(accounts: { avatar_id: nil })
                else
                  query.where(accounts: { avatar_id: nil })
                end
      end
      if params[:name]
        query = query.includes(:account).references(:account).merge(Account.search_by_name(params[:name]))
      end
      query = query.includes([account: [avatar_media: [:frame]], group: [group_member_questions: [:answers]]])
      query = query.paginate_by_max_id(limit_param(DEFAULT_ACCOUNTS_LIMIT), params[:max_id], params[:since_id])
    end
    query
  end

  # def insert_pagination_headers
  #   set_pagination_headers(next_path, prev_path)
  # end

  def next_path
    return if unlimited?

    if records_continue?
      api_v1_group_join_requests_url pagination_params(max_id: pagination_max_id)
    end
  end

  def prev_path
    return if unlimited?

    unless @requests.empty?
      api_v1_group_join_requests_url pagination_params(since_id: pagination_since_id)
    end
  end

  def pagination_max_id
    @requests.last.id
  end

  def pagination_since_id
    @accounts.first.id
  end

  def records_continue?
    @requests.size == limit_param(DEFAULT_ACCOUNTS_LIMIT)
  end

  def pagination_params(core_params)
    params.slice(:limit).permit(:limit).merge(core_params)
  end

  def unlimited?
    params[:limit] == '0'
  end

  def group_account_params
    params.permit(:role, :write_permissions)
  end
end
