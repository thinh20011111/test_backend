# frozen_string_literal: true

class REST::Lightweight::PageLikeSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :created_at
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
end
