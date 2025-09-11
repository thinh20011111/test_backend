# frozen_string_literal: true

class Api::V1::CourseInvitationsController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:accounts' }

  def show
    @course = load_courses.reorder(course_id: :desc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :course_id
    )

    render json: @course, adapter: :json, each_serializer: REST::Course::CourseInvitationSerializer, root: 'data', meta: { total: load_courses.count },
           course_relationships: CourseRelationshipsPresenter.new(@course.pluck(:course_id), current_account.id)
  end

  private

  def load_courses
    CourseInvitation.where(target_account_id: current_account.id, status: :pending)
  end
end
