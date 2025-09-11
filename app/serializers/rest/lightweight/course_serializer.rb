# frozen_string_literal: true

class REST::Lightweight::CourseSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :title, :visibility

  def id
    object.id.to_s
  end
end
