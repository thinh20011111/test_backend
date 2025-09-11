class Api::Admin::AdminMenusController < Api::BaseController
  def index
    @menus = current_account.user.admin_menus

    render json: @menus, adapter: :json, each_serializer: REST::Admin::MenuSerializer,
           root: 'data'
  end

  def list_menu_all
    @menus = Admin::AdminMenu.all

    render json: @menus, adapter: :json, each_serializer: REST::Admin::MenuSerializer,
           root: 'data'
  end
end
