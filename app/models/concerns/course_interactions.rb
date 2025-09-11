# frozen_string_literal: true

module CourseInteractions
  extend ActiveSupport::Concern

  class_methods do

    def follow_course(course_ids, account_id)
      follow_mapping(CourseFollower.where(course_id: course_ids, account: account_id), :course_id)
    end

    def host_course(course_ids, account_id)
      follow_mapping(CourseHost.where(course_id: course_ids, account: account_id), :course_id)
    end

    def invitation_host_course(course_ids, account_id)
      follow_mapping(CourseInvitationHost.where(course_id: course_ids, target_account_id: account_id, status: :pending), :course_id)
    end

    def participant_course(course_ids, account_id)
      follow_mapping(CourseParticipant.where(course_id: course_ids, account: account_id), :course_id)
    end

    private

    def follow_mapping(query, field)
      query.pluck(field).index_with(true)
    end
  end
end
