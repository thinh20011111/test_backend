# frozen_string_literal: true

class Mobile::PushAppNotificationWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  SERVICE_ACCOUNT_FILE = 'service_account.json'
  sidekiq_options queue: 'push', retry: 5

  TTL     = 48.hours.to_s
  URGENCY = 'normal'

  def perform(user_id, notification_id)
    @subscription = User.find(user_id)
    @notification = Notification.find_by!(id: notification_id)

    # Validate required environment variables
    project_id = ENV['FIREBASE_PROJECT_ID'] || ENV['FCM_PROJECT_ID']

    # Check if service account file exists
    unless File.exist?(SERVICE_ACCOUNT_FILE)
      Rails.logger.error "FCM service account file not found: #{SERVICE_ACCOUNT_FILE}"
      return
    end

    marker = Marker.where(timeline: 'notifications', user_id: @subscription.id).first
    count = if marker.nil?
              Notification.where(account_id: @subscription.account_id).count
            else
              Notification.where('id > ?', marker.last_read_id).where(account_id: @subscription.account_id).count
            end
    count = 99 if count > 99

    # Use project ID from environment
    url = 'https://fcm.googleapis.com/v1/projects/notification-social-network/messages:send'

    device_tokens = DeviceToken.where(account_id: @subscription.account_id).order(id: :desc).limit(20)

    device_tokens.each do |device_token|
      next if dynamic_render_content.nil?

      data_notification = {
        "title": 'Emso',
        "body": [render_name, dynamic_render_content['textNone'], dynamic_render_content['textBold']].compact.join(' '),
      }

      # Convert all data values to strings for FCM compliance
      notification_data = {
        'id' => @notification.id.to_s,
        'type' => @notification.type.to_s,
        'activity_id' => @notification.activity_id.to_s,
        'activity_type' => @notification.activity_type.to_s,
        'count' => count.to_s,
      }

      body = {
        message: {
          'token' => device_token.device_token,
          'notification' => data_notification,
          'data' => notification_data,
        },
      }

      Rails.logger.info "FCM request body: #{body.inspect}"

      begin
        response = HTTP.headers('Authorization' => "Bearer #{get_fcm_access_token}").post(url, json: body)

        if response.status.success?
          Rails.logger.info "FCM notification sent successfully to token: #{device_token.device_token[0..10]}..."
        else
          case response.status.code
          when 400
            Rails.logger.error "FCM Bad Request (400): #{response.body}"
            # Don't delete token for 400 errors, might be temporary
          when 404
            Rails.logger.warn "FCM token not found (404), removing invalid token: #{device_token.device_token[0..10]}..."
            device_token.destroy!
          when 410
            Rails.logger.warn "FCM token expired (410), removing token: #{device_token.device_token[0..10]}..."
            device_token.destroy!
          else
            Rails.logger.error "FCM request failed with status #{response.status.code}: #{response.body}"
          end
        end
      rescue HTTP::Error => e
        Rails.logger.error "FCM HTTP error: #{e.message}"
      rescue => e
        Rails.logger.error "FCM unexpected error: #{e.message}"
      end
    end
  rescue ActiveRecord::RecordNotFound, NameError
    true
  end

  private

  def get_fcm_access_token
    scopes = ['https://www.googleapis.com/auth/firebase.messaging']

    begin
      # Tạo thông tin xác thực từ file JSON của tài khoản dịch vụ
      authorizer = Google::Auth::ServiceAccountCredentials.make_creds(
        json_key_io: File.open(SERVICE_ACCOUNT_FILE),
        scope: scopes
      )

      # Lấy OAuth 2.0 access token
      token = authorizer.fetch_access_token!
      token['access_token']
    rescue Errno::ENOENT
      Rails.logger.error "FCM service account file not found: #{SERVICE_ACCOUNT_FILE}"
      raise 'FCM service account file not found'
    rescue JSON::ParserError
      Rails.logger.error "FCM service account file is not valid JSON: #{SERVICE_ACCOUNT_FILE}"
      raise 'FCM service account file is not valid JSON'
    rescue => e
      Rails.logger.error "Failed to get FCM access token: #{e.message}"
      raise "Failed to get FCM access token: #{e.message}"
    end
  end

  def dynamic_render_content
    status = @notification.target_status || {}
    type = @notification.type.to_s

    if type == 'folow'
      return { 'textNone' => 'đã theo dõi bạn' }
    elsif type == 'reblog'
      return { 'textNone' => 'đã chia sẻ bài viết của bạn' }
    elsif type == 'mention'
      return { 'textNone' => 'đã nhắc đến bạn trong một bài viết' }
    elsif type == 'poll'
      return { 'textNone' => 'đã bầu chọn trong cuộc thăm dò của bạn' }
    elsif type == 'friendship_request'
      return { 'textNone' => 'đã gửi cho bạn lời mời kết bạn' }
    elsif type == 'event_invitation'
      return { 'textNone' => 'đã gửi cho bạn lời mời tham gia sự kiện' }
    elsif type == 'event_invitation_host'
      return { 'textNone' => 'đã mời bạn đồng tổ chức sự kiện:' }
    elsif type == 'page_follow'
      return { 'textNone' => 'đã thích' }
    elsif type == 'page_invitation'
      return { 'textNone' => 'đã mời bạn làm quản trị viên ' }
    elsif type == 'page_invitation_follow'
      return { 'textNone' => 'đã mời bạn thích trang' }
    elsif type == 'group_invitation'
      return { 'textNone' => 'đã mời bạn tham gia nhóm' }
    elsif type == 'accept_event_invitation'
      return { 'textNone' => 'đã đồng ý tham gia sự kiện' }
    elsif type == 'accept_event_invitation_host'
      return { 'textNone' => 'đã đồng ý đồng tổ chức sự kiện' }
    elsif type == 'accept_page_invitation'
      return { 'textNone' => 'đã đồng ý làm quản trị viên trang' }
    elsif type == 'accept_page_invitation_follow'
      return { 'textNone' => 'đã chấp nhận lời mời thích trang' }
    elsif type == 'accept_group_invitation'
      return { 'textNone' => 'đã chấp nhận lời mời tham gia nhóm' }
    elsif type == 'accept_friendship_request'
      return { 'textNone' => 'đã chấp nhận lời mời kết bạn' }
    elsif type == 'group_join_request'
      return { 'textNone' => 'đã yêu cầu tham gia' }
    elsif type == 'created_status'
      return { 'textNone' => 'Bài viết của bạn đã sẵn sàng.Bây giờ bạn có thể mở xem' }
    elsif type == 'status_tag'
      return {
        'textNone' => if status['in_reply_to_parent_id'] || status['in_reply_to_id']
                        ' đã nhắc đến bạn trong một bình luận'
                      else
                        ' đã gắn thẻ bạn trong một bài viết'
                      end,
      }
    elsif type == 'comment'
      return {
        'textNone' => "đã bình luận về một bài viết có thể bạn quan tâm: #{status['content']}",
      }
    elsif type == 'approved_group_join_request'
      return {
        'textNone' => 'Quản trị viên đã phê duyệt yêu cầu tham gia của bạn. Chào mừng bạn đến với',
      }
    elsif type == 'course_invitation'
      return { 'textNone' => 'đã mời bạn tham gia khóa học' }
    elsif type == 'product_invitation'
      return { 'textNone' => 'đã mời bạn quan tâm đến sản phẩm' }
    elsif type == 'admin_page_invitation'
      return {
        'textNone' => 'đã mời bạn làm quản trị viên',
        'textBold' => status['page'] ? status['page']['title'] : '',
      }
    elsif type == 'approved_group_status'
      return {
        'textNone' => 'bài viết của bạn tại ' +
                      (status['group'] ? 'nhóm' : 'trang') +
                      (status['group'] ? status['group']['title'] : status['page']['title']) +
                      ' đã được phê duyệt',
      }
    elsif type == 'accept_admin_page_invitation'
      return {
        'textNone' => 'đã đồng ý làm quản trị viên trang',
        'textBold' => status['page'] ? status['page']['title'] : '',
      }
    elsif type == 'recruit_apply'
      return {
        'textNone' => 'đã ứng tuyển vào công việc',
        'textBold' => status['recruit'] ? status['recruit']['title'] : '',
      }
    elsif type == 'recruit_invitation'
      return {
        'textNone' => 'đã mời bạn tham gia tuyển dụng',
        'textBold' => status['recruit'] ? status['recruit']['title'] : '',
      }
    elsif type == 'moderator_page_invitation'
      return {
        'textNone' => 'đã đồng ý làm kiểm duyệt viên trang',
        'textBold' => status['page'] ? status['page']['title'] : '',
      }
    end

    if type == 'favourite'
      {
        'textNone' => 'đã bày tỏ cảm xúc về ' +
          (if status['in_reply_to_parent_id'] || status['in_reply_to_id']
             'bình luận'
           else
             'bài viết'
           end) +
          (if status['page_owner'].nil? && status.account_id == @notification.account_id
             ' của bạn'
           else
             ''
           end) +
          (status['content'] || ''),
      }
    elsif type == 'bad_status'
      { 'textNone' => ', bài viết của bạn đã vi phạm tiêu chuẩn cộng đồng' }
    elsif type == 'status'
      if status['reblog']
        {
          'textNone' => 'đã chia sẻ một bài viết ' +
            (status['reblog']['page'] || status['reblog']['group'] ? 'trong' : ''),
        }
      elsif status['page_owner']
        {
          'textNone' => if status['post_type'] == 'event_shared'
                          'đã tạo một sự kiện '
                        else
                          "có một bài viết mới: #{status['content'] || ''}"
                        end,
        }
      elsif status['group'] || status['page']

        {
          'textNone' => if status['post_type'] == 'event_shared'
                          'đã tạo một sự kiện trong '
                        else
                          'có tạo bài viết trong '
                        end,
          'textBold' => if status['post_type'] == 'event_shared'
                          "#{status['group'] ? 'nhóm' : 'trang'} #{status['group'] ? status['group']['title'] : status['page']['title']}"
                        else
                          "#{status['group'] ? 'nhóm' : 'trang'} #{status['group'] ? status['group']['title'] : status['page']['title']}"
                        end,
        }
      elsif status['post_type'] == 'moment'
        { 'textNone' => 'đã đăng một khoảnh khắc mới' }
      elsif status['post_type'] == 'watch'
        { 'textNone' => 'đã đăng một video mới trong watch' }
      elsif status['post_type'] == 'question'
        { 'textNone' => 'đã đặt một câu hỏi' }
      elsif status['post_type'] == 'target'
        { 'textNone' => 'đã đặt một mục tiêu mới' }
      else
        { 'textNone' => "đã tạo bài viết mới #{status['content'] || ''}" }
      end
    end
  end

  def render_name
    status = @notification.status
    account = @notification.from_account

    case @notification['type']
    when 'event_invitation_host'
      account['display_name']
    when 'status'
      status_group_title = status&.group&.title
      status_page_title = status&.page&.title
      status_group_title || status_page_title || account['display_name']
    else
      account['display_name']
    end
  end

  def get_image_url
    static_image = 'https://s3.hn-1.cloud.cmctelecom.vn/sn-web/icon.png'
    unless [:bad_status, :bad_comemnt].include?(@notification.type)
      static_image = @notification.account.link_avatar_url
    end
    static_image
  end
end
