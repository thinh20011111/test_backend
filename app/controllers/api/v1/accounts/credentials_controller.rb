# frozen_string_literal: true

class Api::V1::Accounts::CredentialsController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:accounts' }, except: [:update]
  before_action -> { doorkeeper_authorize! :write, :'write:accounts' }, only: [:update]
  before_action :require_user!

  def show
    @account = current_account
    render json: @account, serializer: REST::CredentialAccountSerializer
  end

  def update
    @account = current_account
    update_params = account_params
    if params.key?(:display_name) && !@account.update_display_name_at.nil? && (@account.update_display_name_at > 60.days.ago)
      raise Mastodon::ValidationError, 'Sau 60 ngày mới có thể đổi tên'
    end
    if params.key?(:header)

      @media_attachment = if params[:header][:id]
                            current_account.media_attachments.includes(:status).where(status: { page_id: nil, group_id: nil }).or(MediaAttachment.where(status_id: nil)).find(params[:header][:id])
                          else
                            current_account.media_attachments.create!(file: params[:header][:file])
                          end

      album_header = Album.find_by(account: current_account, category: :banner, group: nil, page: nil)
      if album_header.nil?
        album_header = Album.create!(account: current_account, title: 'Ảnh bìa', category: :banner)
      end

      if @media_attachment.status_media&.post_type == 'account_banner'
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
        @status_banner = create_status([@media_attachment[:id]], album_header, :account_banner, params[:header][:status])
      end
      update_params = update_params.merge(banner_status: @status_banner)

      update_media_params = { status: @status_banner, status_media: @status_banner, album: album_header, description: params[:header][:status] }

      update_media_params[:show_url] = params[:header][:show_url] if params[:header].key?(:show_url)
      update_media_params[:frame_id] = params[:header][:frame_id] if params[:header].key?(:frame_id)

      @media_attachment.update(update_media_params)
    end
    if params.key?(:avatar)

      @media_attachment = if params[:avatar][:id]
                            current_account.media_attachments.includes(:status).where(status: { page_id: nil, group_id: nil }).or(MediaAttachment.where(status_id: nil)).find(params[:avatar][:id])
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

      album_avatar = Album.find_by(account: current_account, category: :avatar, group: nil, page: nil)
      if album_avatar.nil?
        album_avatar = Album.create!(account: current_account, title: 'Ảnh đại diện', category: :avatar)
      end

      if @media_attachment.status_media&.post_type == 'account_avatar'
        @status_avatar = @media_attachment.status_media
        @status_avatar.update(updated_at: Time.now.utc)
      else
        if @media_attachment.status_media
          dup_media = @media_attachment.dup
          dup_media.status_id = nil
          dup_media.status_media_id = nil
          dup_media.file = @media_attachment.file
          dup_media.save
          @media_attachment = dup_media
        end
        @status_avatar = create_status([@media_attachment[:id]], album_avatar, :account_avatar, params[:avatar][:status])
      end

      update_params = update_params.merge(avatar_status: @status_avatar)
      update_media_params = { status: @status_avatar, status_media: @status_avatar, album: album_avatar, description: params[:avatar][:status] }

      update_media_params[:show_url] = params[:avatar][:show_url] if params[:avatar].key?(:show_url)
      update_media_params[:frame_id] = params[:avatar][:frame_id] if params[:avatar].key?(:frame_id)

      @media_attachment.update(update_media_params)
    end

    if params.key?(:hobby_ids)
      hobbies = Category.find(params[:hobby_ids])
      post_categories = AccountPostCategory.where(category_id: params[:hobby_ids]).select(:post_category_id)
      post_categories.each do |post_category|
        @suggestion = SuggestionPostCategory.where(post_category_id: post_category.post_category_id, account_id: @account.id).first_or_initialize
        if !@suggestion.persisted?
          @suggestion.source_type = 'hobby'
          @suggestion.save
        else
          @suggestion.increment!(:views_count)
        end
      end
      update_params = update_params.merge(hobbies: hobbies)
      # Đồng bộ user sang gorse
      account.update_category_label([], hobbies.pluck(:text))
    end
    UpdateAccountService.new.call(@account, update_params, raise_error: true)
    UserSettingsDecorator.new(current_user).update(user_settings_params) if user_settings_params
    ActivityPub::UpdateDistributionWorker.perform_async(@account.id)
    render_empty_success
  rescue StandardError => e
    error = { message: e.message, backtrace: e.backtrace.first(5).join("\n") }
    request_data = { request_method: request.request_method, fullpath: request.fullpath, remote_ip: request.remote_ip, headers: request.headers.env.select { |k, _| k.start_with?('HTTP_') } }
    SendNotificationToAdmin.perform_async(error.to_json, request_data.to_json, params.to_json, current_account.id)
    render json: { error: e.message }, status: 422
  end

  private

  def account_params
    params.permit(:display_name, :username, :note, :locked, :bot, :discoverable, fields_attributes: [:name, :value])
  end

  def user_settings_params
    return nil if params[:source].blank?

    source_params = params.require(:source)

    {
      'setting_default_privacy' => source_params.fetch(:privacy, @account.user.setting_default_privacy),
      'setting_default_sensitive' => source_params.fetch(:sensitive, @account.user.setting_default_sensitive),
      'setting_default_language' => source_params.fetch(:language, @account.user.setting_default_language),
    }
  end

  def create_status(media_ids, album, post_type, status)
    @status = PostStatusService.new.call(
      current_user.account,
      text: status,
      media_ids: media_ids,
      visibility: params[:visibility],
      with_rate_limit: true,
      album_id: album[:id],
      post_type: post_type
    )
    album&.increment!('statuses_count')
    album&.increment!('media_count')
    @status
  end
end
