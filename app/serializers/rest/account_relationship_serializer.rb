# frozen_string_literal: true

class REST::AccountRelationshipSerializer < ActiveModel::Serializer
  attributes :id, :status, :visibility, :start_date
  belongs_to :partner, serializer: REST::Lightweight::AccountSerializer
  belongs_to :relationship_category, serializer: REST::RelationshipCategorySerializer
end
