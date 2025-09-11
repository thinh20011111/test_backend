# frozen_string_literal: true

class REST::StatusEarnMoneySerializer < ActiveModel::Serializer
    include RoutingHelper

    attributes :id, :status
end