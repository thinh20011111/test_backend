# frozen_string_literal: true

class REST::Marketplace::DetailsSizeChartSerializer < ActiveModel::Serializer
  attributes :id, :account_id, :title, :measurement_ids, :measurements_unit, :size_chart_category_id, :created_at, :updated_at

  belongs_to :page, serializer: REST::Lightweight::PageSerializer
  has_many :size_chart_informations, serializer: REST::Marketplace::SizeChartInformationSerializer
  has_many :products, serializer: REST::Product::ProductSizeChartSerializer

  def id
    object.id.to_s
  end

  def account_id
    object.id.to_s
  end

  def size_chart_informations
    object.size_chart_informations.group_by(&:line)
  end
end
