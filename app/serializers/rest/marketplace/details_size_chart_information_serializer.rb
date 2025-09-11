# frozen_string_literal: true

class REST::Marketplace::DetailsSizeChartInformationSerializer < ActiveModel::Serializer
  attributes :id, :title, :value, :line, :measurement_id

  # belongs_to :measurement, serializer: REST::Marketplace::MeasurementSerializer

  def id
    object.id.to_s
  end

  def title
    object.measurement.title
  end
end
