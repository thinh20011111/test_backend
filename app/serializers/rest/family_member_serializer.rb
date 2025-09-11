# frozen_string_literal: true

class REST::FamilyMemberSerializer < ActiveModel::Serializer
  include RoutingHelper
  attributes :id, :status, :visibility, :start_date
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :partner, serializer: REST::Lightweight::AccountSerializer
  belongs_to :family_relationship_category, serializer: REST::FamilyRelationshipCategorySerializer
end
