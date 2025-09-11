class Api::V1::AccountSettingsController < Api::BaseController
  MIN_START_TIME_OFFSET = 5.minutes.freeze
  PAGES_PER_PAGE = 50

  include Authorization
  before_action -> { doorkeeper_authorize! :write }
  before_action :require_user!

  def show
    @account_setting = current_account.account_setting
    if @account_setting.nil?
      @account_setting = AccountSetting.create(account: current_account, allow_post_status: :friend, allow_view_status: :friend, allow_tagging: :friend_of_friend, allow_view_tagging: :friend, friend_list_visibility: :public, following_visibility: :public, follower_visibility: :public)
    end
    render json: current_account.account_setting, serializer: REST::AccountSettingSerializer
  end

  def create
    @account_setting = current_account.account_setting
    if @account_setting.nil?
      @account_setting = AccountSetting.create(account: current_account, allow_post_status: :friend, allow_view_status: :friend, allow_tagging: :friend_of_friend, allow_view_tagging: :friend, friend_list_visibility: :public, following_visibility: :public, follower_visibility: :public)
    end
    @account_setting.update(account_setting_params)
    render json: @account_setting, serializer: REST::AccountSettingSerializer
  end

  private

  def account_setting_params
    params.permit(
      :allow_post_status, :allow_view_status, :allow_tagging, :allow_view_tagging, :review_tag_on_profile,
      :allow_call_sound, :allow_chat_sound, :auto_open_chatbox, :review_tag_on_feed,
      :friend_list_visibility, :following_visibility, :follower_visibility, :who_can_follow_me, :public_post_comment,
      :public_post_notification, :public_profile_info, :off_preview, :comment_ranking, monitored_keywords: []
    )
  end
end
