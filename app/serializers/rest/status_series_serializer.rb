# frozen_string_literal: true

class REST::StatusSeriesSerializer < ActiveModel::Serializer
  attributes :order
  belongs_to :status, serializer: REST::Lightweight::StatusSeriesSerializer
end
