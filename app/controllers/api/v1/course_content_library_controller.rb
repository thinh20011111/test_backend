# frozen_string_literal: true

class Api::V1::CourseContentLibraryController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!

  def index
    @list_attachments = list_attachments
    render json: @list_attachments, each_serializer: REST::MediaAttachmentSerializer
  end

  private

  def list_attachments
    @list_attachments = MediaAttachment.where(id: CourseLessonAttachment.pluck(:attachment_id), account: current_account)
    @list_attachments.order(id: :asc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id]
    )
  end
end
