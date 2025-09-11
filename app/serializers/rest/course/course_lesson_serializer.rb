# frozen_string_literal: true

class REST::Course::CourseLessonSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :title, :description_lesson, :course_chapter_id, :ordinal_number, :lesson_attachments_count, :created_at, :updated_at
  has_many :course_lesson_attachments, serializer: REST::Course::CourseLessonAttachmentSerializer

  def id
    object.id.to_s
  end

  def course_chapter_id
    object.course_chapter_id.to_s
  end
end
