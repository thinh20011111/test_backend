# frozen_string_literal: true

class REST::Page::PageLikeSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :created_at, :updated_at
  belongs_to :page, serializer: REST::Lightweight::PageSerializer
end
