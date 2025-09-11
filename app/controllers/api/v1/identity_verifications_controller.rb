# frozen_string_literal: true

class Api::V1::IdentityVerificationsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action :require_user!
  before_action :set_identity_verification, only: [:update, :show]

  def index
    @identity_verification = current_account.status_identity_verification
    if @identity_verification.blank?
      raise Mastodon::ValidationError, 'Bạn chưa có yêu cầu xác minh danh tính nào'
    end
    render json: @identity_verification, serializer: REST::IdentityVerificationSerializer
  end

  def show
    render json: @identity_verification, serializer: REST::IdentityVerificationSerializer
  end

  def create
    if current_account.identity_verification
      raise Mastodon::ValidationError, 'Tài khoản này đã được xác minh danh tính'
    end
    raise Mastodon::ValidationError, 'Tài khoản đang được phê duyệt' if IdentityVerification.exists?(account_id: current_account.id, status: :pending)
    # @identity_verification = IdentityVerification.find_by(account_id: current_account.id, status: ['pending', 'rejected', 'approved'])
    # if @identity_verification.present?
    #   raise Mastodon::ValidationError, 'Tài khoản này không thể tạo mới yêu cầu xác minh danh tính'
    # end

    @identity_card_front = set_identity_card_front

    @identity_card_back = set_identity_card_back

    @identity_verification_video = set_identity_verification_video

    @identity_verification = IdentityVerification.find_or_initialize_by(account_id: current_account.id)
    if @identity_verification.new_record? || @identity_verification.status == 'rejected'
      @identity_verification.assign_attributes(
        status: :pending,
        name: params[:name],
        phone_number: params[:phone_number],
        identity_card_front: @identity_card_front,
        identity_card_back: @identity_card_back,
        identity_verification_video: @identity_verification_video
      )
      @identity_verification.save!
      push_message
    end
    render json: @identity_verification, serializer: REST::IdentityVerificationSerializer
  end

  def update
    if current_account.identity_verification
      raise Mastodon::ValidationError, 'Tài khoản này đã được xác minh danh tính'
    end
    if @identity_verification.blank?
      raise Mastodon::ValidationError, 'Bạn chưa có yêu cầu xác minh danh tính nào'
    end

    @identity_card_front         = set_identity_card_front
    @identity_card_back          = set_identity_card_back
    @identity_verification_video = set_identity_verification_video

    # if @identity_verification.status == 'pending'
    #   raise Mastodon::ValidationError, 'Yêu cầu xác minh danh tính cá nhân đang được EMSO xử lý, xin vui lòng chờ kết quả.'
    # elsif @identity_verification.status == 'rejected'
    @identity_verification.update!(identity_card_front: @identity_card_front,
                                   identity_card_back: @identity_card_back,
                                   identity_verification_video: @identity_verification_video,
                                   status: :pending,
                                   name: params[:name],
                                   phone_number: params[:phone_number])
    push_message
    render json: @identity_verification, serializer: REST::IdentityVerificationSerializer
    # else
    #   raise Mastodon::ValidationError, 'Không thể cập nhật'
    # end
  end

  def check_identity_account
    IdentityVerification.where(account_id: current_account.id,
                               status: :pending).exists?
  end

  private

  def push_message
    image_urls = []
    [@identity_card_front, @identity_card_back, @identity_verification_video].each do |media_attachment|
      s3_object = media_attachment.file.s3_object

      # Copy sang key mới
      new_key = ENV['S3_FOLDER_PORTAL'].to_s + '/' + s3_object.key

      new_object = s3_object.bucket.object(new_key)

      # Thực hiện copy
      puts "#{ENV['PAPERCLIP_PREFIX'].to_s.empty? ? '' : ENV['PAPERCLIP_PREFIX'] + '/'}#{s3_object.bucket_name}/#{s3_object.key}"
      new_object.copy_from(copy_source: "#{ENV['PAPERCLIP_PREFIX'].to_s.empty? ? '' : ENV['PAPERCLIP_PREFIX'] + '/'}#{s3_object.bucket_name}/#{s3_object.key}")

      image_urls << new_object.public_url
      # Xoá object cũ
      # s3_object.delete
    end
    payload =
      {
        "id": current_account.id.to_s,
        "full_name": current_account.display_name,
        "email": current_user.email,
        "subject": 'Yêu cầu xác minh danh tính cá nhân',
        "type": 'verify',
        "verification_name": params[:name],
        "phone_number": params[:phone_number],
        "detailed_description": '',

        "identity_verification_id": @identity_verification.id,
        "attachment_url": image_urls,
      }
    ContactMessageProducer.call(payload)
  end

  def set_identity_verification
    @identity_verification = current_account.status_identity_verification
  end

  def set_identity_card_front
    if params[:identity_card_front]
      media = MediaAttachment.find_by!(account: current_account, id: params[:identity_card_front][:id])
      media.update!(attachment_linked: true)
      media
    end
  end

  def set_identity_card_back
    if params[:identity_card_back]
      media = MediaAttachment.find_by!(account: current_account, id: params[:identity_card_back][:id])
      media.update!(attachment_linked: true)
      media
    end
  end

  def set_identity_verification_video
    if params[:identity_verification_video]
      media = MediaAttachment.find_by!(account: current_account, id: params[:identity_verification_video][:id])

      # identity_verification_video_url = full_asset_url(media.file.url(:original))

      # media.update_column(:show_url, identity_verification_video_url)
      if media.file.meta['original']['duration'] > 30
        media.destroy!
        raise Mastodon::ValidationError, 'Thời lượng video tối đa là 30 giây'
      end
      media
    end
  end
end
