# frozen_string_literal: true

class Api::V1::ComplainsController < Api::BaseController
  include Authorization
  # before_action :require_user!

  def create
    render json: { error: 'This method requires an authenticated user' }, status: 403 if !current_user || !current_user.confirmed? || !current_user.approved?
    raise Mastodon::ValidationError, 'Entity không hợp lệ' unless ComplainReport::ALLOWED_ENTITY.include?(params[:entity_type])
    raise Mastodon::ValidationError, 'Tối đa là 6 hình ảnh và 1 video' if params[:complain_images].present? && params[:complain_images].size > 7
    entity_class = params[:entity_type].constantize
    entity = entity_class.find_by!(id: params[:entity_id])
    if params[:entity_type] == 'Account' && (entity.id != current_account.id)
      raise Mastodon::ValidationError, 'Không có quyền tạo khiếu nại'
      # elsif entity.account_id != current_account.id
      #   raise Mastodon::ValidationError, 'Không có quyền tạo khiếu nại'
    end
    # raise Mastodon::ValidationError, "#{params[:entity_type]} chưa bị khóa" if entity.report_violation_id.nil?
    # raise Mastodon::ValidationError, 'Đã khiếu nại' if entity.complain_id.present?

    @media_attachments = MediaAttachment.where(account: current_account, id: params[:complain_images])
    image_urls = []
    @media_attachments.each do |media_attachment|
      s3_object = media_attachment.file.s3_object

      # Copy sang key mới
      new_key = ENV['S3_FOLDER_PORTAL'].to_s + '/' + s3_object.key

      new_object = s3_object.bucket.object(new_key)

      # Thực hiện copy
      new_object.copy_from(copy_source: "#{ENV['PAPERCLIP_PREFIX'].to_s.empty? ? '' : ENV['PAPERCLIP_PREFIX'] + '/'}#{s3_object.bucket_name}/#{s3_object.key}")

      image_urls << new_object.public_url
    end

    ComplainManagementProducer.call(
      type: convert_entity_name,
      activity_id: complain_params[:entity_id],
      activity_class_name: complain_params[:entity_type],
      receiver_account_id: {
        id: current_account.id.to_s,
        name: current_account.display_name,
        email: current_user.email,
      },
      descriptions: complain_params[:note],
      media_attachment: image_urls
    )

    render_empty_success
  end

  private

  def convert_entity_name
    case params[:entity_type]
    when 'Page', 'Event', 'Group', 'Recruit', 'Project', 'Comment', 'Tag'
      "#{complain_params[:entity_type].to_s.downcase}_complain"
    when 'Account'
      'user_complain'
    when 'Status'
      'post_complain'
    when 'Music'
      'song_complain'
    else
      raise Mastodon::ValidationError, 'Loại entity không hợp lệ'
    end
  end

  def complain_params
    params.permit(:entity_id, :entity_type, :note)
  end

  def notify_staff!
    User.staff.includes(:account).each do |u|
      next unless u.allows_report_emails?
      AdminMailer.new_report(u.account, @complain).deliver_later
    end
  end
end
