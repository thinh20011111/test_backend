# frozen_string_literal: true

class Api::V1::Accounts::AlbumsController < Api::BaseController
  include Authorization
  before_action -> { doorkeeper_authorize! :read, :'read:lists' }
  before_action :require_user!
  before_action :set_account, except: [:media_attachments]

  def index
    @lists = load_album.paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :id
    )
    render json: @lists, each_serializer: REST::AlbumSerializer
  end

  private

  def media_type_scope
    if params[:media_type] == 'video'
      MediaAttachment.video_type
    elsif params[:media_type] == 'image'
      MediaAttachment.image_type
    end
  end

  def set_account
    @account = Account.find(params[:account_id])
    raise ActiveRecord::RecordNotFound if @account.blocking?(current_account) || current_account.blocking?(@account)
  end

  def load_album
    default_scope = if @account.suspended?
                      []
                    else
                      @account.albums.includes(media_attachment: [:frame]).where(page_id: nil, group_id: nil)
                              .reorder(category: :desc, created_at: :desc)
                    end
    visibilities = [:public]
    if @account[:id] != current_account[:id]
      visibilities.push(:friend) if @account.friends?(current_account)
      default_scope = default_scope.where(visibility: visibilities)
    end
    default_scope
  end
end
