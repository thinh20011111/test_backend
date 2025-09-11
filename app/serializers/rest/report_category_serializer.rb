# frozen_string_literal: true

class REST::ReportCategorySerializer < ActiveModel::Serializer
  attributes :id, :text, :description
end
