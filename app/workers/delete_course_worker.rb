class DeleteCourseWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(course_id)
    course = Course.find_by(id: course_id)
    return unless course

    course.course_hosts.destroy_all
    course.course_followers.destroy_all
    course.course_invitations.destroy_all
    course.course_invitation_hosts.destroy_all
    course.course_chapters.destroy_all
    course.course_participants.destroy_all
    course.course_faqs.destroy_all

    Status.where(course_id: course.id) do |statuses|
      RemovalWorker.push_bulk(statuses) do |status|
        [status.id]
      end
    end

    course.destroy
  end
end
