# frozen_string_literal: true

class REST::Lightweight::AlbumSerializer < ActiveModel::Serializer
  include RoutingHelper
  attributes :id, :title, :description, :visibility, :media_count, :statuses_count, :created_at, :category
end
