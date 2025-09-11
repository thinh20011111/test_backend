# frozen_string_literal: true

class Api::V1::Accounts::FeaturedContentsController < Api::BaseController
  include Authorization
  before_action -> { doorkeeper_authorize! :read, :'read:lists' }
  before_action :require_user!
  before_action :set_account
  before_action :set_account_featured_content, only: :media_attachments
  before_action :set_featured, only: :show

  def index
    @lists = load_album.paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :id
    )
    render json: @lists, each_serializer: REST::AccountFeaturedContentSerializer
  end

  def show
    render json: @featured_content, serializer: REST::AccountFeaturedContentSerializer
  end

  def media_attachments
    media_attachments = @account_featured_content.media_attachments.reorder(:id).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :id
    )

    render json: media_attachments, each_serializer: REST::MediaAttachmentSerializer
  end

  private

  def set_account
    @account = Account.find(params[:account_id])
    raise ActiveRecord::RecordNotFound if @account.blocking?(current_account) || current_account.blocking?(@account)
  end

  def set_account_featured_content
    @account_featured_content = @account.account_featured_contents.find(params[:id])
  end

  def load_album
    if @account.suspended?
      []
    else
      @account.account_featured_contents.includes(featured_attachments: [media_attachment: [:frame]])
              .reorder(id: :desc)
    end
  end

  def set_featured
    @featured_content = AccountFeaturedContent.find(params[:id])
  end
end
