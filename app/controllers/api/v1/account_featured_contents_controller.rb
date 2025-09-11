# frozen_string_literal: true

class Api::V1::AccountFeaturedContentsController < Api::BaseController
  include Authorization
  before_action -> { doorkeeper_authorize! :read, :'read:lists' }
  before_action :require_user!
  before_action :set_featured_content, only: [:update, :destroy]

  def create
    @media = current_account.media_attachments.find(featured_content_params[:media_ids])
    raise Mastodon::ValidationError, 'Không tìm thấy file' if @media.blank?
    @featured_content = current_account.account_featured_contents.create!(banner_id: featured_content_params[:banner_id] || featured_content_params[:media_ids][0], title: featured_content_params[:title], media_attachments: @media, media_count: @media.length)

    render json: @featured_content, serializer: REST::AccountFeaturedContentSerializer
  end

  def update
    if featured_content_params.key?(:title)
      @featured_content.update(title: featured_content_params[:title])
    end
    if featured_content_params.key?(:media_ids)
      @media = current_account.media_attachments.find(featured_content_params[:media_ids])
      raise Mastodon::ValidationError, 'Không tìm thấy file' if @media.blank?
      @featured_content.update(media_attachments: @media, media_count: @media.length, banner_id: featured_content_params[:banner_id] || featured_content_params[:media_ids][0])
    end
    render json: @featured_content, serializer: REST::AccountFeaturedContentSerializer
  end

  def destroy
    @featured_content.destroy!
    render_empty_success
  end

  private

  def set_featured_content
    @featured_content = current_account.account_featured_contents.find(params[:id])
  end

  def featured_content_params
    params.permit(
      :title,
      :banner_id,
      media_ids: []
    )
  end
end
