# frozen_string_literal: true

class REST::Marketplace::SizeChartInformationSerializer < ActiveModel::Serializer
  attributes :id, :measurement_id, :value, :line

  def serializable_hash(_a, _b, _options = {})
    @object.map do |line, some_models|
      { line: line, informations: serialized_items(some_models) }
    end
  end

  private

  def serialized_items(items)
    items.map do |item|
      REST::Marketplace::DetailsSizeChartInformationSerializer.new(item, root: false)
    end
  end

end
