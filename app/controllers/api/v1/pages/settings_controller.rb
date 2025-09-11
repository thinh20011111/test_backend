# frozen_string_literal: true

class Api::V1::Pages::SettingsController < Api::BaseController
  include Authorization

  before_action :require_user!
  before_action :set_page

  def update
    authorize @page, :update?
    if @page.page_setting.nil?
      PageSetting.create(settings_params.merge(page: @page))
    else
      @page.page_setting.update!(settings_params)
    end
    if @page.page_setting.previous_changes.present?
      content = @page.page_setting.previous_changes.map do |attr_name, _attr_value|
        if attr_name == 'age_restrictions'
          'giới hạn độ tuổi' if attr_name != 'updated_at'
        elsif attr_name == 'visitor_posts'
          'giới hạn người dùng đăng bài' if attr_name != 'updated_at'
        end
      end
      PageManagementHistory.create!(account: @current_account, description: "[#{current_user.account_id}] đã thay đổi #{content.compact.join(',')}.",
                                    page: @page, payload: params, url: request.original_url, activity_type: 'page_info')
    end

    render json: @page.page_setting, serializer: REST::Page::PageSettingSerializer
  end

  def show
    if @page.page_setting.nil?
      PageSetting.create(default_settings.merge(page: @page))
    end
    render json: @page.page_setting, serializer: REST::Page::PageSettingSerializer
  end

  private

  def set_page
    @page = Page.find(params[:page_id])
  end

  def default_settings
    { visitor_posts: :allow, age_restrictions: :public }
  end

  def settings_params
    params.permit(:visitor_posts, :age_restrictions)
  end
end
