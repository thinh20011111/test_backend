# frozen_string_literal: true

class REST::GroupStatusAlertSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :keywords
  belongs_to :status, serializer: REST::Lightweight::StatusAlertSerializer
  belongs_to :comment, serializer: REST::CommentSerializer
end
