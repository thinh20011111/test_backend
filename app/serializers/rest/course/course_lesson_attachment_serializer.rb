# frozen_string_literal: true

class REST::Course::CourseLessonAttachmentSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :course_lesson_id, :created_at, :updated_at
  belongs_to :attachment, serializer: REST::MediaAttachmentSerializer

  def id
    object.id.to_s
  end

  def course_lesson_id
    object.course_lesson_id.to_s
  end
end
