# frozen_string_literal: true

class REST::RelationshipCategorySerializer < ActiveModel::Serializer
  include RoutingHelper
  attributes :id, :name, :has_partner
end
