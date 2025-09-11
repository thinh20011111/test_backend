# frozen_string_literal: true

class REST::Page::PageStatusAlertSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :keywords
  belongs_to :status, serializer: REST::Lightweight::StatusAlertSerializer
  belongs_to :comment, serializer: REST::CommentSerializer
end
