# frozen_string_literal: true

class REST::WatchHistorySerializer < ActiveModel::Serializer
  include RoutingHelper
  attributes :id, :action_type, :created_at
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :status, serializer: REST::Lightweight::StatusSerializer
end
