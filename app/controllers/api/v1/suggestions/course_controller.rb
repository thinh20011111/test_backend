# frozen_string_literal: true

class Api::V1::Suggestions::CourseController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read }, only: [:show]
  before_action :require_user!, only: [:show]

  def show
    @course = Course.where(id: CourseFollower.select(:course_id)
                              # .where('created_at >= ?', 3.days.ago)
                              .where.not(account_id: current_account.id, course_id: CourseParticipant.where(account_id: current_account.id).select(:course_id))
                              .group(:course_id)
                              .order('COUNT(course_id) DESC')
                              .limit(limit_param(20)))

    render json: @course,
           each_serializer: REST::Course::ListCourseSerializer
  end
end
