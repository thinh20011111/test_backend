class Api::V1::PagesController < Api::BaseController
  PAGES_PER_PAGE = 50

  include Authorization
  include RoutingHelper
  include AddressConcern
  include AccountSync
  before_action -> { doorkeeper_authorize! :write }, except: [:index, :show, :linked_groups]

  before_action :require_user!, except: [:linked_groups]
  before_action :set_page, except: [:index, :create, :validate_username, :search]
  before_action :set_media, only: [:update]

  def index
    @pages = load_pages
    render json: @pages, each_serializer: REST::Lightweight::LitePageSerializer, page_relationships: relationships
  end

  def search
    @pages = Page.reorder(last_status_at: :desc).page(params[:page]).per(limit_param(20))
    @pages = @pages.search_by_title(params[:keyword]) if params[:keyword]
    if params[:category_ids]
      @pages = @pages.where(page_categories: { id: params[:category_ids] })
    end
    @pages = @pages.where.not(location: nil).where.not(address: nil) if truthy_param?(:with_location)
    render json: @pages, each_serializer: REST::Page::PageSerializer, page_relationships: relationships
  end

  def lock_page
    authorize @page, :owner?

    unless @page.status == 'active'
      raise Mastodon::ValidationError, 'Trang đang trong quá trình khóa'
    end

    @page.update(status: 'pending', request_at: Time.now.utc)
    RemoveGorseStatusProducer.call({ entity_id: @page.id.to_s, entity_type: Page })
    UserRedisSearch.remove_status_by_entity(@page)
    id_lock_page_worker = LockPageWorker.perform_in(7.days, params[:id], 'locked')
    @page.update(job_worker_id: id_lock_page_worker)
    render json: @page, each_serializer: REST::Page::PageSerializer
  end

  def unlock_page
    authorize @page, :owner?
    if %w(closed wait_close).include?(@page.status)
      raise Mastodon::ValidationError, 'Bạn không thể tự mở khóa trang này.'
    end
    @page.update(status: 'active', request_at: Time.now.utc)
    if @page.job_worker_id
      id_lock_page_worker = @page.job_worker_id
      if id_lock_page_worker.nil?
        raise Mastodon::ValidationError, 'Page này chưa bị khóa.'
      end
      Sidekiq::ScheduledSet.new.find_job(id_lock_page_worker).try(:delete)
      @page.update(job_worker_id: nil)
    end
    render json: @page, each_serializer: REST::Page::PageSerializer
  end

  def show
    authorize @page, :publish?
    # page_age = @page.page_access_age

    # if current_account.age < page_age && !@page.page_accounts.where(account_id: current_account.id, role: [:admin, :moderator]).exists?
    #   raise Mastodon::ValidationError, "Bạn không thể truy cập Trang #{@page.title}, vì Trang #{@page.title} giới hạn độ tuổi dưới #{page_age}"
    # end
    ActiveRecord::Base.connected_to(role: :writing) do
      @shortcut = Shortcut.where(account: current_account, entity: @page).first_or_initialize
      if @shortcut.persisted?
        @shortcut.update(updated_at: Time.now.utc)
      else
        @shortcut.save
      end
      if @page.page_purpose == 'sell_products'
        page_account = PageAccount.where(page: @page, account: current_account).first
        page_account.increment!(:score) if page_account.present?
      end
    end

    render json: @page, serializer: REST::Page::PageSerializer, page_relationships: relationship
  end

  def pined_status
    authorize @page, :publish?
    if @page.pined_status.nil?
      render json: {}
    else
      render json: @page.pined_status || Status.new, serializer: REST::StatusSerializer,
             status_relationships: StatusRelationshipsPresenter.new([@page.pined_status.id] + [@page.pined_status.reblog_of_id].compact, current_account.id)
    end
  end

  def validate_username
    if params[:username].nil?
      raise Mastodon::ValidationError, 'Tên người dùng không được để trống'
    end

    unless params[:username].match?(Page::USERNAME_RE)
      raise Mastodon::ValidationError, 'Tên người dùng không hợp lệ'
    end
    @user = Page.find_by(username: params[:username])
    if @user
      raise Mastodon::ValidationError, 'Tên người dùng đã tồn tại'
    end
    render_empty_success
  end

  def create
    admin_page_count = Page.includes(:page_accounts).where(page_accounts: { account: current_account, role: %w(owner admin moderator) }).size
    if admin_page_count >= 50 && !truthy_param?(:is_place)
      raise Mastodon::ValidationError, 'Tài khoản của bạn đã đạt tối đa số lượng 50 page có thể làm quản trị viên.'
    end
    if params[:province_id].present? || params[:district_id].present? || params[:ward_id].present?
      check_address!
    end
    identity_verification_page_personal = current_account.identity_verification && params[:page_type] == 'personal'
    @page = if truthy_param?(:is_place)
              Page.create!(page_params.merge(account: current_account, is_place: true))
            else
              Page.create!(page_params.merge(account: current_account, identity_verification: identity_verification_page_personal))
            end
    update_params = set_media
    @page.update(update_params)
    FollowPageService.new.call(current_account, @page)
    render json: @page, serializer: REST::Page::PageSerializer, page_relationships: relationship
  end

  def sync_page
    sync_page_params = params.permit(:id, :products_count, :count_approval_products, :approval_time, :count_return_products, :rating_product_count, :rating)
    @page = Page.find_by(id: sync_page_params[:id])
    authorize @page, :update?
    @page.update(sync_page_params)
    render_empty_success
  end

  def update
    authorize @page, :update?
    if params[:province_id].present? || params[:district_id].present? || params[:ward_id].present?
      check_address!
    end
    if params.key?(:title) && params[:title] != @page.title
      existing_request = RequestChangeTitlePage.find_by(page_id: @page.id)
      if existing_request
        if existing_request.new_title.present?
          raise Mastodon::ValidationError, 'Trang đang trong quá trình phê duyệt tên mới'
        else
          existing_request.update(new_title: params[:title], account_id: @page.account_id, note_admin: nil)
        end
      else
        RequestChangeTitlePage.create!(page_id: @page.id, account_id: @page.account_id, new_title: params[:title])
      end
      render json: 'Yêu cầu thay đổi tên thành công!'
      return
    end
    @page.update!(page_params)
    if @page.previous_changes
      @page.update(district_id: nil, ward_id: nil) if @page.previous_changes[:province_id] && !@page.previous_changes[:district_id]
      @page.update(ward_id: nil) if @page.previous_changes[:district_id] && !@page.previous_changes[:ward_id]
      fields = [:title, :description, :email, :phone_number, :whatsapp_number, :website, :policy_link,
                :impressum, :products, :addition_information, :is_published, :hours_type,
                :temporary_hours_status]
      content = @page.previous_changes.map do |attr_name, attr_value|
        if fields.include?(attr_name.to_sym)
          field_name = I18n.t("activerecord.attributes.page.#{attr_name}", default: attr_name.humanize)
          "đã thay đổi #{field_name} từ #{attr_value[0]} thành #{attr_value[1]}"
        end
      end
      if @page.previous_changes[:avatar_id]
        PageManagementHistory.create!(account: @current_account, description: "[#{current_user.account_id}] đã cập nhật ảnh đại diện",
                                      page: @page, payload: params, url: request.original_url, activity_type: 'page_info')
      end
      if @page.previous_changes[:banner_id]
        PageManagementHistory.create!(account: @current_account, description: "[#{current_user.account_id}] đã cập nhật ảnh bìa",
                                      page: @page, payload: params, url: request.original_url, activity_type: 'page_info')
      end
      if !content.empty? && !content.compact.empty?
        PageManagementHistory.create!(account: @current_account, description: "[#{current_user.account_id}] #{content.compact.join(',')}",
                                      page: @page, payload: params, url: request.original_url, activity_type: 'page_info')
      end
    end

    render json: @page, serializer: REST::Page::PageSerializer, page_relationships: relationship
  end

  def destroy
    authorize @page, :update?
    @page.destroy
    render_empty_success
  end

  def popular_video
    @media_attachment = MediaAttachment.video_type.joins(status: [:status_stat]).where(status: { page: @page }).where.not(status_media_id: nil).reorder(view_3s: :desc).first
    if @media_attachment.nil?
      render json: {}
    else
      render json: @media_attachment, serializer: REST::MediaAttachmentSerializer
    end
  end

  def link_group
    if params[:group_id].present?
      group = Group.find_by!(id: params[:group_id])
      authorize group, :update_account?
      PageGroup.where(page: @page, group: group).first_or_create
      PageManagementHistory.create!(account: @current_account,
                                    description: "[#{current_user.account_id}] đã liên kết Trang với nhóm #{group.title}",
                                    page: @page,
                                    payload: params,
                                    url: request.original_url,
                                    activity_type: 'page_group')
      render_empty_success
    end
  end

  def remove_linked_group
    if params[:group_id].present?
      group = Group.find_by!(id: params[:group_id])
      authorize group, :update_account?
      page_group = PageGroup.where(page: @page, group: group).first
      if page_group.present?
        page_group.delete
        PageManagementHistory.create!(account: @current_account,
                                      description: "[#{current_user.account_id}] đã xóa liên kết Trang với nhóm #{group.title}",
                                      page: @page,
                                      payload: params,
                                      url: request.original_url,
                                      activity_type: 'page_group')
        render_empty_success
      end
    end
  end

  def linked_groups
    groups = @page.groups.order(id: :asc).paginate_by_max_id(
      limit_param(5),
      params[:max_id],
      params[:since_id]
    )
    render json: groups, each_serializer: REST::GroupSerializer
  end

  def statistics
    now = Time.zone.now
    statuses = Status.where(in_reply_to_id: nil, page: @page, created_at: now.beginning_of_week..now)
    interactions = Status.where(reblog_of_id: statuses.select(:id)).count +
                   Status.where(in_reply_to_id: statuses.select(:id)).count +
                   Favourite.where(status_id: statuses.select(:id)).count
    follows = PageFollow.where(page: @page, created_at: now.beginning_of_month..now).count
    prev_week = PageStatistic.where(page: @page, time_range: :week, time_identity: (now - 1.week).strftime('%G%V').to_i).first
    if prev_week.blank?
      start_time = 1.week.ago.beginning_of_week
      end_time = 1.week.ago.end_of_week
      time_identity = 1.week.ago.strftime('%G%V').to_i
      prev_statuses = Status.where(in_reply_to_id: nil, created_at: start_time..end_time, page_owner_id: @page.id)
      prev_week = PageStatistic.create!({
                                          page_id: @page.id,
                                          time_range: :week,
                                          time_identity: time_identity,
                                          post_count:  prev_statuses.count,
                                          interaction_count: Status.where(reblog_of_id: prev_statuses.select(:id)).count +
                                                             Status.where(in_reply_to_id: prev_statuses.select(:id)).count +
                                                             Favourite.where(status_id: prev_statuses.select(:id)).count,
                                        })
    end
    prev_month = PageStatistic.where(page: @page, time_range: :month, time_identity: (now - 1.month).strftime('%Y%m').to_i).first
    if prev_month.blank?
      start_time = 1.month.ago.beginning_of_month
      end_time = 1.month.ago.end_of_month
      time_identity = 1.month.ago.strftime('%Y%m').to_i
      prev_month = PageStatistic.create!({
                                           page_id: @page.id,
                                           time_range: :month,
                                           time_identity: time_identity,
                                           new_follow_count: PageFollow.where(page_id: @page.id, created_at: start_time..end_time).count,
                                         })
    end
    prev_interaction = prev_week&.interaction_count || 0
    prev_follow = prev_month&.new_follow_count || 0
    owner_id = PageAccount.find_by(page: @page, role: :owner)&.account_id
    approver = @page.account_approve_id || IdentityVerification.find_by(account_id: owner_id)&.from_account_id
    render json: {
      page: @page.slice(:phone_number, :created_at, :title, :email, :approval_time).merge(owner: Account.find_by(id: owner_id)&.display_name, approver: Account.find_by(id: approver)&.display_name),
      current_week_posts: statuses.count,
      current_week_interactions: interactions,
      current_month_follows: follows,
      report_count: @page.count_report || 0,
      prev_week_interactions: prev_interaction,
      prev_month_follows: prev_follow,
      interaction_diff: interactions - prev_interaction,
      follow_diff: follows - prev_follow,
      interaction_percent: prev_interaction.positive? && interactions.positive? ? (interactions - prev_interaction) * 100 / prev_interaction : nil,
      follow_percent: prev_follow.positive? && follows.positive? ? (follows - prev_follow) * 100 / prev_follow : nil,
    }
  end

  def block_chat_page
    sync_api_chat(block_chat_params, current_account, 'block_page')
    render_empty_success
  end

  def unblock_chat_page
    page_id = block_chat_params[:roomId].split('_')[0]
    page = Page.find(page_id)
    if block_chat_params['checkBlock'] == true
      if PageBlock.where(page_id: page_id, target_account_id: current_account.id).exists?
        raise Mastodon::ValidationError, 'Bạn chưa bỏ chặn user'
      end
    elsif BlockPage.where(page_id: page_id, account_id: current_account.id).exists?
      raise Mastodon::ValidationError, 'Bạn chưa bỏ chặn page'
    end

    sync_api_chat(block_chat_params, current_account, 'unblock_page')
    render_empty_success
  end

  private

  def set_page
    @page = if params[:id].to_s.match?(/\A\d+\z/)
              Page.where(id: params[:id]).or(Page.where(username: params[:id])).first!
            else
              Page.find_by!(username: params[:id])
            end
  end

  def page_params
    @page_categories = if params[:page_category_ids]
                         PageCategory.find(params[:page_category_ids])
                       else
                         []
                       end
    params[:title] = params[:title].strip if params[:title].present?
    new_params = params.permit(:title, :description, :page_category_ids, :place_id, :banner_status, :avatar_status, :address,
                               :email, :phone_number, :whatsapp_number, :website, :policy_link, :impressum, :products, :page_type, :page_purpose,
                               :addition_information, :is_published, :hours_type, :temporary_hours_status, :button_key, :username,
                               :province_id, :district_id, :ward_id, :zip, monitored_keywords: [], differently_open_offerings: [[:status, :value]], location: [:lat, :lng],
                               schedule: [{ mon: [:open, :close] }, { tue: [:open, :close] }, { wed: [:open, :close] }, { thu: [:open, :close] },
                                          { fri: [:open, :close] }, { sat: [:open, :close] }, { sun: [:open, :close] }])
                       .merge(button_value: params[:button_value])
    field_keys = [:avatar, :banner, :page_category_ids]

    fields = [{ avatar_status: @status_avatar }, { banner_status: @status_banner }, { page_categories: @page_categories }]
    field_keys.each_with_index do |field, index|
      if params.key?(field.to_s)
        new_params = new_params.merge(fields[index])
      end
    end
    new_params
  end

  def block_chat_params
    params.permit(:roomId, :checkBlock)
  end

  def set_media
    update_params = {}
    if params[:avatar]

      @media_attachment = if params[:avatar][:id]
                            MediaAttachment.includes(:status).find(params[:avatar][:id])
                          else
                            begin
                              current_account.media_attachments.create!(file: params[:avatar][:file])
                            rescue Paperclip::Errors::NotIdentifiedByImageMagickError
                              render json: { error: 'Không thể tải file của bạn! Kích thước ảnh không phù hợp' }, status: 422
                              return
                            rescue Paperclip::Error
                              render json: { error: 'Không thể tải file của bạn! Kích thước ảnh không phù hợp' }, status: 422
                              return
                            end
                          end

      album_avatar = Album.where(account: current_account, category: :avatar, group: nil, page: @page).first
      if album_avatar.nil?
        album_avatar = Album.create!(account: current_account, title: 'Ảnh đại diện', category: :avatar, page: @page)
      end

      if @media_attachment.status_media&.post_type == 'page_avatar' && @media_attachment.status_media&.page_id == @page.id

        @media_attachment.status_media.update(updated_at: Time.now.utc)
        @status_avatar = @media_attachment.status_media
      else
        if @media_attachment.status_media
          dup_media = @media_attachment.dup
          dup_media.status_id = nil
          dup_media.status_media_id = nil
          dup_media.file = @media_attachment.file
          dup_media.save
          @media_attachment = dup_media
        end
        @status_avatar = create_status([@media_attachment[:id]], album_avatar, :page_avatar, params[:avatar][:status])
      end
      update_params = update_params.merge(avatar_status: @status_avatar)
      @media_attachment.update(show_url: params[:avatar][:show_url], status: @status_avatar, status_media: @status_avatar, album: album_avatar, description: params[:avatar][:status], attachment_linked: true, frame_id: params[:avatar][:frame_id])
    end
    if params[:banner]
      @media_attachment = if params[:banner][:id]
                            MediaAttachment.includes(:status).find(params[:banner][:id])
                          else
                            current_account.media_attachments.create!(file: params[:banner][:file])
                          end

      album_banner = Album.where(account: current_account, category: :banner, group: nil, page: @page).first
      if album_banner.nil?
        album_banner = Album.create!(account: current_account, title: 'Ảnh bìa', category: :banner, page: @page)
      end

      if @media_attachment.status_media&.post_type == 'page_banner' && @media_attachment.status_media&.page_id == @page.id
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
        @status_banner = create_status([@media_attachment[:id]], album_banner, :page_banner, params[:banner][:status])
      end
      @media_attachment.update(show_url: params[:banner][:show_url], status: @status_banner, status_media: @status_banner, album: album_banner, description: params[:banner][:status], attachment_linked: true, frame_id: params[:banner][:frame_id])
      update_params = update_params.merge(banner_status: @status_banner)
    end
    update_params
  end

  def relationships(**options)
    PageRelationshipsPresenter.new(@pages.pluck(:id), current_user.account_id, **options)
  end

  def relationship(**options)
    PageRelationshipsPresenter.new([@page[:id]], current_user.account_id, **options)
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
      page_owner_id: @page[:id],
      page_id: @page[:id]
    )
    album&.increment!('statuses_count')
    album&.increment!('media_count')
    @status
  end

  def load_pages
    cached_pages
  end

  def cached_pages
    @pages = Page.order(id: :desc).includes(:page_accounts, :page_categories, :page_categories_pages)
                 .where(page_accounts: { account: current_account })
    @pages = @pages.search_by_title(params[:keyword]) if params[:keyword]
    if params[:category_ids]
      @pages = @pages.where(page_categories: { id: params[:category_ids] })
    end
    if params[:shop_mall]
      @pages = @pages.where(shop_mall: params[:shop_mall])
    end

    if params[:roles]
      @pages = @pages.includes(:page_accounts).where(page_accounts: { role: params[:roles] })
    end

    if params[:page_purpose]
      @pages = @pages.where(page_purpose: params[:page_purpose])
      @pages = @pages.reorder(nil).order('page_accounts.score DESC, pages.id DESC') if params[:page_purpose] == 'sell_products'
    end
    if params[:status]
      @pages = @pages.where(status: params[:status])
    end
    cache_collection(@pages.page((params[:page] || 1).to_i).per(limit_param(DEFAULT_STATUSES_LIMIT)), Page, [:avatar_media])
  end
end
