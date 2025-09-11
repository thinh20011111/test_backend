# frozen_string_literal: true

class REST::AccountDisplayFieldSerializer < ActiveModel::Serializer
  include RoutingHelper
  attributes :field, :visibility
end