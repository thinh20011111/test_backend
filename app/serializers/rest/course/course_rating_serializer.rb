# frozen_string_literal: true

class REST::Course::CourseRatingSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :course_id, :account_id, :rating, :created_at, :updated_at
  belongs_to :comment, serializer: REST::StatusSerializer

  def id
    object.id.to_s
  end

  def course_id
    object.course_id.to_s
  end

  def account_id
    object.account_id.to_s
  end
end
