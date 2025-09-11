# frozen_string_literal: true

class REST::FamilyRelationshipCategorySerializer < ActiveModel::Serializer
  include RoutingHelper
  attributes :id, :name, :code
end