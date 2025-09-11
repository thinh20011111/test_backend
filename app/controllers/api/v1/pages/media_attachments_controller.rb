# frozen_string_literal: true

class Api::V1::Pages::MediaAttachmentsController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:statuses' }
  before_action :set_page

  def index
    @media_attachments = load_media_attachments
    render json: @media_attachments, each_serializer: REST::Lightweight::MediaAttachmentSerializer,
           status_relationships: StatusRelationshipsPresenter.new(@media_attachments.pluck(:status_media_id).compact, current_account.id)
  end

  private

  def set_page
    @page = Page.find(params[:page_id])
  end

  def media_type_scope
    if params[:media_type] == 'video'
      MediaAttachment.video_type
    elsif params[:media_type] == 'image'
      MediaAttachment.image_type
    end
  end

  def load_media_attachments
    @media_attachments = MediaAttachment.where(owner_id: @page.id, owner_type: 'Page')
                                        .where.not(post_category_id: [Status::CATEGORY_DOC_HAI])
                                        .order(id: :desc)

    @media_attachments = @media_attachments.where(post_type: params[:post_type]) if params[:post_type].present?

    @media_attachments = @media_attachments.merge!(media_type_scope) if params[:media_type].present?
    includes = [:sound, :frame, :status, status_media: [:status_stat]]

    cache_collection_paginated_by_id(
      @media_attachments,
      MediaAttachment,
      limit_param(DEFAULT_STATUSES_LIMIT),
      { max_id: params[:max_id] || 9_223_372_036_854_775_807, since_id: params[:since_id], min_id: params[:min_id] },
      includes
    )
  end
end
