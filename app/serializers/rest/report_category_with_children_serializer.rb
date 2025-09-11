# frozen_string_literal: true

class REST::ReportCategoryWithChildrenSerializer < ActiveModel::Serializer
  attributes :id, :text, :description
  has_many :children, serializer: REST::ReportCategorySerializer
end
