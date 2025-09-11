class Api::V1::Projects::MediaAttachmentsController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:statuses' }
  before_action :set_project

  def index
    @media_attachments = load_media_attachments.page(params[:page]).per(limit_param(20))
    includes = [:sound, :frame, :status, status_media: [:status_stat]]
    @media_attachments = cache_collection(@media_attachments, MediaAttachment, includes)
    render json: @media_attachments, each_serializer: REST::Lightweight::MediaAttachmentSerializer,
           status_relationships: StatusRelationshipsPresenter.new(@media_attachments.pluck(:status_media_id).compact, current_account.id)
  end

  private

  def set_project
    @project = Project.find(params[:project_id])
  end

  def media_type_scope
    if params[:media_type] == 'video'
      MediaAttachment.video_type
    elsif params[:media_type] == 'image'
      MediaAttachment.image_type
    end
  end

  def load_media_attachments
    @media_attachments = MediaAttachment.where(owner_id: @project.id, owner_type: 'Project')
                                        .where.not(post_category_id: [Status::CATEGORY_DOC_HAI])
                                        .order(id: :desc)
    @media_attachments.merge!(media_type_scope) if params[:media_type].present?
    if params[:media_type] == 'video' && params[:post_type].blank?
      @media_attachments = @media_attachments.where.not(post_type: 'moment')
    end
    @media_attachments = @media_attachments.where(post_type: params[:post_type]) if params[:post_type].present?
    @media_attachments
  end
end
