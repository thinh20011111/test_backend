class Api::V1::GroupsController < Api::BaseController
  GROUPS_PER_PAGE = 50
  include Authorization

  # before_action -> { doorkeeper_authorize! :read, :'read:groups' }, only: [:index, :show]
  before_action -> { doorkeeper_authorize! :write, :'write:groups' }, except: [:index, :show]

  before_action :require_user!, except: [:index, :show]
  before_action :set_group, except: [:index, :create, :by_category, :by_tag]

  def index
    case current_tab
    when 'featured'
      # @group_ids = FetchGroupsService.new.call('featured', current_account)
      @groups = Group.where(deleted_at: nil).where.not(id: current_account.group_accounts.select(:group_id)).where(is_archived: false, is_private: false, is_visible: true).reorder(statuses_count: :desc).page(params[:page]).per(limit_param(20))

    when 'friend'
      unless current_user
        render json: { error: 'This method requires an authenticated user' }, status: 422
      end

      @groups = Group.where(deleted_at: nil)
                     .joins(:group_accounts)
                     .where(group_accounts: { account: current_account.friends.without_suspended.without_locked })
                     .where.not(status: 'locked')
                     .where.not(id: current_account.group_removed_accounts.select(:group_id))
                     .where.not(id: current_account.group_accounts.select(:group_id))
                     .where(is_archived: false, is_private: false, inactivate_reason: nil)
                     .distinct
    when 'near'
      unless current_user
        render json: { error: 'This method requires an authenticated user' }, status: 422
      end
      @groups = if current_account.general_information&.place_live.present?
                  Group.where(deleted_at: nil).joins(:group_accounts).where.not(group_accounts: { account: current_account })
                       .where(is_archived: false, place: current_account.general_information.place_live)
                else
                  []
                end
    when 'join'
      unless current_user
        render json: { error: 'This method requires an authenticated user' }, status: 422
      end
      scope = Group.where(deleted_at: nil, status: 'active').active.joins(:group_accounts, :category, :banner).where(is_archived: false, group_accounts: { account: current_account }).order(id: :desc)
      scope = scope.merge(Group.joins(:group_accounts).where(group_accounts: { role: 'admin' }).or(Group.where(post_approval_setting: 'NONE'))) if truthy_param?(:with_create_post)
      @groups = scope
    when 'member'
      unless current_user
        return render json: { error: 'This method requires an authenticated user' }, status: 422
      end
      @groups = Group.where(deleted_at: nil).joins(:group_accounts).where(is_archived: false, group_accounts: { account: current_account, role: :member }).order("group_accounts.id #{params[:time] == 'oldest' ? 'ASC' : 'DESC'}")
    when 'admin'
      unless current_user
        render json: { error: 'This method requires an authenticated user' }, status: 422
      end
      @groups = Group.where(deleted_at: nil).joins(:group_accounts).where(is_archived: false, group_accounts: { account: current_account, role: [:admin, :moderator] }).order(id: :desc)
      if params[:page_id].present?
        page_group_ids = PageGroup.where(page_id: params[:page_id]).pluck(:group_id)
        if page_group_ids.any?
          @groups = @groups.where.not(id: page_group_ids)
        end
      end
    end
    if @groups.present?
      @groups = @groups.search_by_title(params[:keyword]) if params[:keyword]
      if params[:category_id].present?
        @groups = @groups.where(
          is_archived: false,
          category_id: params[:category_id]
        )
      end
      if params[:tag].present?
        @groups = @groups.matches_array(:tags, '||', params[:tag]).order(member_count: :desc)
      end

      if params[:is_private].present?
        @groups = @groups.where(is_private: params[:is_private])
      end
    end
    count = @groups.count
    @groups = @groups.page(params[:page]).per(limit_param(20))
    @groups = cache_collection(@groups, Group, [:banner, :category])
    render json: @groups, adapter: :json, each_serializer: REST::GroupSerializer,
           group_relationships: GroupRelationshipsPresenter.new(@groups.pluck(:id), current_account.id),
           root: 'data', meta: { total: count }
  end

  def by_category
    unless current_user
      return render json: { error: 'This method requires an authenticated user' }, status: 422
    end

    page = Integer(params[:page] || 1)

    groups = if params[:category_id].present?
               Group.where(
                 is_archived: false,
                 category_id: params[:category_id]
               )
                    .order(member_count: :desc)
                    .page(page)
                    .per(GROUPS_PER_PAGE)
             else
               []
             end
    @groups = cache_collection(@groups, Group, [:banner, :category])
    render json: groups, each_serializer: REST::GroupSerializer
  end

  def by_tag
    unless current_user
      return render json: { error: 'This method requires an authenticated user' }, status: 422
    end

    groups = if params[:tag].present?
               Group.matches_array(:tags, '||', params[:tag]).order(member_count: :desc)
             else
               []
             end
    @groups = cache_collection(@groups, Group, [:banner, :category])
    render json: groups, each_serializer: REST::GroupSerializer
  end

  def show
    authorize @group, :show?
    ActiveRecord::Base.connected_to(role: :writing) do
      @shortcut = Shortcut.where(account: current_account, entity: @group).first_or_initialize
      if @shortcut.persisted?
        @shortcut.update(updated_at: Time.now.utc)
      else
        @shortcut.save
      end
    end
    render json: @group, serializer: REST::GroupSerializer, individual_group: true, group_relationships: GroupRelationshipsPresenter.new([@group[:id]], current_user.account_id)
  end

  def create
    group_count = GroupAccount.where(account_id: current_account.id).count(:group_id)
    if group_count >= 5000
      raise Mastodon::ValidationError, 'Tài khoản của bạn đã đạt tối đa số lượng 5000 nhóm có thể tham gia.'
    end
    @group = Group.create!(group_params.merge(account: current_account, banner_status: @status_media))
    if params[:cover_image].present?
      @status_media = set_status_media
    end
    if @status_media
      @status_media.update(group: @group)
      @group.update(banner_status: @status_media)
    end
    render json: @group, serializer: REST::GroupSerializer
  end

  def update
    authorize @group, :update_account?
    if params[:cover_image].present?
      @status_media = set_status_media
      @group.update!(banner_status: @status_media)
    end
    if params.has_key?(:is_private) && !truthy_param?(:is_private) && @group.is_private
      raise Mastodon::ValidationError, 'Nhóm riêng tư không thể chỉnh sửa về nhóm công khai'
    end
    @group.update!(group_params)
    if @group.previous_changes[:inactivate_reason]
      if @group[:inactivate_reason].nil?
        GroupActivityLog.create!(account: @current_account, description: "[#{current_user.account_id}] đã tiếp tục nhóm.",
                                 group: @group, payload: [], url: request.original_url, activity_type: 'settings', partner_id: params[:account_id])
      else
        GroupActivityLog.create!(account: @current_account, description: "[#{current_user.account_id}] đã tạm dừng nhóm.",
                                 group: @group, payload: [], url: request.original_url, activity_type: 'settings', partner_id: params[:account_id])
      end
    end

    render json: @group, serializer: REST::GroupSerializer
  end

  def leave_group
    @join_request = GroupJoinRequest.where(group: @group, account_id: current_account.id, status: :pending)
    if @join_request.count.positive?
      @join_request.destroy_all
      GroupMemberAnswer.where(account_id: current_account.id, question_id: @group.group_member_questions.pluck(:id)).destroy_all
    else
      authorize @group, :leave?
      LeaveGroupService.new.call(@group, current_account)
    end

    render json: @group, serializer: REST::GroupRelationshipSerializer, relationships: relationships
  end

  def follow_group
    @group_account = GroupAccount.where(group: @group, account: current_account).first
    @group_account.update!(follow: true)
    render json: @group, serializer: REST::GroupRelationshipSerializer, relationships: relationships
  end

  def unfollow_group
    @group_account = GroupAccount.where(group: @group, account: current_account).first
    @group_account.update!(follow: false)
    render json: @group, serializer: REST::GroupRelationshipSerializer, relationships: relationships
  end

  def destroy
    authorize @group, :destroy?
    @group.discard!
    DeleteGroupWorker.perform_async(@group.id)
    render_empty_success
  end

  def destroy_status
    authorize @group, :destroy_status?

    status = Status.find(params[:status_id])
    GroupUnlinkStatusService.new.call(current_account, @group, status)
    render_empty_success
  end

  def approve_status
    authorize @group, :approve_status?

    status = Status.find(params[:status_id])
    GroupApproveStatusService.new.call(current_account, @group, status)
    render_empty_success
  end

  def member_search
    # authorize @group, :allow_if_is_group_admin_or_moderator?
    if params[:q].present?
      @accounts = Group.search_for_members(@group, params, DEFAULT_ACCOUNTS_LIMIT)
      render json: @accounts, each_serializer: REST::AccountSerializer
    else
      render json: []
    end
  end

  def removed_accounts_search
    authorize @group, :allow_if_is_group_admin_or_moderator?

    @accounts = Group.search_for_removed_accounts(@group, params[:q].strip, DEFAULT_ACCOUNTS_LIMIT)
    render json: @accounts, each_serializer: REST::AccountSerializer
  end

  def validate_username
    if params[:username].nil?
      raise Mastodon::ValidationError, 'Tên người dùng không được để trống'
    end

    unless params[:username].match?(/\A#{Page::USERNAME_RE}\z/i)
      raise Mastodon::ValidationError, 'Tên người dùng không hợp lệ'
    end
    @group = Group.find_by(groupname: params[:username])
    if @group
      raise Mastodon::ValidationError, 'Tên người dùng đã tồn tại'
    end
    render_empty_success
  end

  def get_activity_member
    unless current_user
      return render json: { error: 'This method requires an authenticated user' }, status: 422
    end

    account_id = params[:account_id]
    group_id = params[:group_id]
    @statuses = Status.where(account_id: account_id, group_id: group_id)
    render json: @statuses, each_serializer: REST::StatusSerializer
  end

  private

  def relationships
    GroupRelationshipsPresenter.new([@group.id], current_user.account_id)
  end

  def set_status_media
    if params[:cover_image]
      @media_attachment = if params[:cover_image][:id]
                            MediaAttachment.find(params[:cover_image][:id])
                          else
                            current_account.media_attachments.create!(file: params[:cover_image][:file], show_url: params[:cover_image][:show_url])
                          end

      album_banner = Album.where(account: current_account, category: :banner, group: @group, page: nil).first
      if album_banner.nil?
        album_banner = Album.create!(account: current_account, title: 'Ảnh bìa', category: :banner, group: @group)
      end

      if @media_attachment.status_media&.post_type == 'group_banner' && @media_attachment.status_media&.group_id == @group.id
        @status_banner = @media_attachment.status_media
        @status_banner.update(updated_at: Time.now.utc)
      else
        if @media_attachment.status_media
          dup_media = @media_attachment.dup
          dup_media.status_id = nil
          dup_media.status_media_id = nil
          dup_media.file = @media_attachment.file
          dup_media.save
          @media_attachment = dup_media
        end
        @status_banner = create_status([@media_attachment[:id]], album_banner, :group_banner, params[:cover_image][:status])
      end
      @media_attachment.update(status: @status_banner, status_media: @status_banner, album: album_banner, description: params[:cover_image][:status], show_url: params[:cover_image][:show_url], frame_id: params[:cover_image][:frame_id])
      @status_banner
    end
  end

  def current_tab
    tab = 'featured'
    tab = params[:tab] if %w(featured member admin new friend near join).include? params[:tab]
    tab
  end

  def set_group
    @group = Group.where(id: params[:id]).or(Group.where(username: params[:id])).first!
  end

  def group_params
    thep = params.permit(:title, :username, :cover_image, :description, :is_private, :tags, :is_visible, :category_id, :slug, :place_id, :inactivate_reason, :post_approval_setting, :post_permission_setting, monitored_keywords: [])
    thep[:tags] = thep[:tags].split(',') unless thep[:tags].nil?
    thep[:cover_image] = nil if thep[:cover_image] == 'undefined'
    # thep[:inactivate_reason] = nil if thep[:inactivate_reason].blank?
    thep
  end

  def create_status(media_ids, album, post_type, status)
    @status = PostStatusService.new.call(
      current_user.account,
      text: status,
      media_ids: media_ids,
      visibility: params[:visibility],
      with_rate_limit: true,
      album_id: album[:id],
      post_type: post_type,
      group_id: @group[:id]
    )
    album&.increment!('statuses_count')
    album&.increment!('media_count')
    @status
  end
end
