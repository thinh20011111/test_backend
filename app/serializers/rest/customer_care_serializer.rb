# frozen_string_literal: true

class REST::CustomerCareSerializer < ActiveModel::Serializer
  include RoutingHelper
  attributes :id, :describe, :created_at, :updated_at

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :page, serializer: REST::Lightweight::PageSerializer
end
