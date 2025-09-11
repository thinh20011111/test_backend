class Api::Admin::HumanResourcesController < Api::BaseController
  include AccountSync

  before_action :validate_user!
  before_action :find_user_by_id, only: [:show, :update, :destroy]

  def index
    page = params[:page] || 1
    @list = load_human_resources
    @total = @list.count
    @current_list = @list.select('users.id, display_name, phone_number, email, hr_created_at, hr_updated_at, admin, moderator')
                         .page(page)
                         .per(limit_param(10))

    render json: @current_list, adapter: :json, each_serializer: REST::Admin::HumanResourceSerializer,
           root: 'data', meta: { total: @total }
  end

  def create
    @user = find_user_by_email(user_params[:email])
    user_roles = determine_user_roles(user_params[:type_user])
    @user.update(admin: user_roles[:admin], moderator: user_roles[:moderator], hr_created_at: Time.now.utc, hr_updated_at: Time.now.utc)

    handle_sync_user_marketplace(user_roles)
    create_menu_admin if user_roles[:admin]

    render json: @user, serializer: REST::Admin::HumanResourceSerializer
  end

  def show
    render json: @user, serializer: REST::Admin::HumanResourceSerializer
  end

  def update
    array_menus = user_update_params[:roles].length.positive? ? user_update_params[:roles].split(',').map(&:to_i) : []
    user_roles = determine_user_roles(user_params[:type_user])

    admin_menu_codes = Admin::AdminMenu.where(id: array_menus).pluck('code')

    if user_roles[:moderator] && admin_menu_codes.include?(Admin::AdminMenu::MODULE_HR_CODE)
      raise Mastodon::ValidationError, 'Member không có quyền truy cập nhân sự.'
    end

    if user_roles[:admin] && !admin_menu_codes.include?(Admin::AdminMenu::MODULE_HR_CODE)
      raise Mastodon::ValidationError, 'Admin không thể xóa menu nhân sự.'
    end

    @user.update(admin: user_roles[:admin], moderator: user_roles[:moderator], hr_updated_at: Time.now.utc)
    handle_sync_user_marketplace(user_roles)
    destroy_menu_admin
    update_menu_admin(array_menus) if array_menus.length.positive?

    render json: @user, serializer: REST::Admin::HumanResourceSerializer
  end

  def destroy
    @user.update(admin: false, moderator: false, hr_updated_at: Time.now.utc)

    handle_sync_user_marketplace({ admin: false, moderator: false })
    destroy_menu_admin

    render json: @user, serializer: REST::Admin::HumanResourceSerializer
  end

  private

  def load_human_resources
    @list = User.where.not(hr_created_at: nil)
                .where(admin: true)
                .or(User.where(moderator: true))
                .order(hr_created_at: :desc)
                .joins(:account)

    @list = @list.merge(Account.where(Account.arel_table[:display_name].matches("%#{params[:display_name]}%"))) if params[:display_name]
    @list
  end

  def user_params
    params.permit(:email, :type_user)
  end

  def user_update_params
    params.permit(:roles, :type_user)
  end

  def determine_user_roles(type_user)
    {
      admin: type_user == 'admin',
      moderator: type_user == 'member',
    }
  end

  def find_user_by_email(email)
    @user = User.select('users.id, display_name, phone_number, email, hr_created_at, hr_updated_at, admin, moderator, chosen_languages, account_id, locale')
                .where(email: email,
                       admin: false,
                       moderator: false)
                .joins(:account)
                .first!
  end

  def find_user_by_id
    @user = User.select('users.id, display_name, phone_number, email, hr_created_at, hr_updated_at, admin, moderator, chosen_languages, account_id, locale')
                .where(id: params[:id])
                .where(admin: true)
                .or(User.where(moderator: true).where(id: params[:id]))
                .where.not(hr_created_at: nil)
                .joins(:account)
                .first!
  end

  def create_menu_admin
    @admin_menus = Admin::AdminMenu.all
    user_menu_records = @admin_menus.map do |admin_menu|
      { user_id: @user.id, admin_menu_id: admin_menu.id }
    end
    Admin::UserMenu.insert_all(user_menu_records)
  end

  def destroy_menu_admin
    Admin::UserMenu.where(user_id: @user.id).delete_all
  end

  def update_menu_admin(admin_menu_ids)
    user_menu_records = admin_menu_ids.map do |admin_menu_id|
      { user_id: @user.id, admin_menu_id: admin_menu_id }
    end
    Admin::UserMenu.insert_all(user_menu_records)
  end

  def handle_sync_user_marketplace(user_roles)
    token = Doorkeeper::AccessToken.where(resource_owner_id: @user.id, revoked_at: nil).select(:token, :id)
    token = token.map(&:attributes)

    body = {
      "account_id": @user.account_id,
      "user_id": @user.id,
      "tokens": token.pluck('token'),
      "admin": user_roles[:admin],
      "moderator": user_roles[:moderator],
    }

    sync_user_marketplace(body)
  end
end
