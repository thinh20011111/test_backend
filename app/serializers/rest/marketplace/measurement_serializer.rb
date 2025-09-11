# frozen_string_literal: true

class REST::Marketplace::MeasurementSerializer < ActiveModel::Serializer
  attributes :id, :title, :code, :measurement_type, :size_chart_category_id, :values, :created_at, :updated_at

  def id
    object.id.to_s
  end
end
