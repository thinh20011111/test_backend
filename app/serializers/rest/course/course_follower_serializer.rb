# frozen_string_literal: true

class REST::Course::CourseFollowerSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :created_at, :updated_at
  belongs_to :account, serializer: REST::AccountSerializer
  belongs_to :course, serializer: REST::Course::CourseSerializer
  def id
    object.id.to_s
  end
end