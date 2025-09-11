# frozen_string_literal: true

class REST::Course::CourseChapterSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :title, :ordinal_number, :lesson_count, :created_at, :updated_at

  def id
    object.id.to_s
  end
end