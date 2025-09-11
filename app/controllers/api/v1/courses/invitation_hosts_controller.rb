# frozen_string_literal: true

class Api::V1::Courses::InvitationHostsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }

  before_action :require_user!
  before_action :set_course

  def invitation_respond
    ApplicationRecord.transaction do
      if params[:status] == 'rejected'
        CourseInvitationHost.where(course: @course, target_account: current_account, status: :pending).update(status: params[:status])
        render json: { message: 'ok', type: params[:status] }
      elsif params[:status] == 'approved'
        @course_host = CourseHost.where(course_id: @course.id, account_id: current_account.id).first
        @course_invitation = CourseInvitationHost.find_by!(course: @course, target_account: current_account)
        if @course_host.nil?
          @course_host = CourseHost.where(course: @course, account: current_account).first_or_create!
        end
        CourseInvitationHost.where(course: @course, target_account: current_account, status: :pending).update(status: 'approved')
        # LocalNotificationWorker.perform_async(@course_invitation.account_id, @course_invitation.id, @course_invitation.class.name, :accept_course_invitation_host)
        LocalNotificationProducer.call({ receiver_account_id: @course_invitation.account_id, activity_id: @course_invitation.id, activity_class_name: @course_invitation.class.name, type: :accept_course_invitation_host })
        render_empty_success
      end
    end
  end

  def show
    @invitation = load_course_invitation_hosts.paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :account_id
    )
    render json: @invitation, each_serializer: REST::Course::CourseInvitationHostSerializer, root: 'data', meta: { total: load_course_invitation_hosts.count }
  end

  private

  def set_course
    @course = Course.find(params[:course_id])
  end

  def load_course_invitation_hosts
    scope = @course.course_invitation_hosts.includes([:target_account]).reorder(:id)
    scope = scope.where(status: params[:status]) if params[:status]
    scope
  end
end
