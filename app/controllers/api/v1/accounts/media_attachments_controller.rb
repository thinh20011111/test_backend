# frozen_string_literal: true

class Api::V1::Accounts::MediaAttachmentsController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:statuses' }
  before_action :set_account
  before_action :require_user!

  def index
    @media_attachments = load_media_attachments.page(params[:page]).per(limit_param(20))
    includes = [:sound, :frame, :status, status_media: [:status_stat]]
    @media_attachments = cache_collection(@media_attachments, MediaAttachment, includes)
    render json: @media_attachments, each_serializer: REST::Lightweight::MediaAttachmentSerializer,
           status_relationships: StatusRelationshipsPresenter.new(@media_attachments.pluck(:status_media_id).compact, current_account.id)
  end

  private

  def set_account
    @account = Account.find(params[:account_id])
    raise Mastodon::NotPermittedError if @account.locked? || @account.suspended? || current_account.excluded_from_timeline_account_ids.include?(params[:account_id].to_i)
  end

  def media_type_scope
    if params[:media_type] == 'video'
      MediaAttachment.video_type
    elsif params[:media_type] == 'image'
      MediaAttachment.image_type
    end
  end

  def load_media_attachments
    @media_attachments = MediaAttachment.where(owner_id: @account.id, owner_type: 'Account')
                                        .where.not(post_category_id: [Status::CATEGORY_DOC_HAI])
                                        .order(id: :desc)
    @media_attachments.merge!(media_type_scope) if params[:media_type].present?
    if params[:media_type] == 'video' && params[:post_type].blank?

      @media_attachments = @media_attachments.where.not(post_type: 'moment')
    end
    @media_attachments = @media_attachments.where(post_type: params[:post_type]) if params[:post_type].present?

    if current_account.friends?(@account)
      @media_attachments.where(visibility: [:public, :friend])
    elsif current_account.id != @account.id
      @media_attachments.where(visibility: [:public])
    end
    @media_attachments
  end
end
