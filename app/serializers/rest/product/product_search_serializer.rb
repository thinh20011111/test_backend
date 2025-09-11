# frozen_string_literal: true

class REST::Product::ProductSearchSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :account_id, :title, :description, :brand, :visibility, :rating, :rating_count, :sold, :followers_count, :created_at, :updated_at
  belongs_to :page, serializer: REST::Lightweight::PageSerializer
  has_many :product_image_attachments, serializer: REST::Product::ProductImageAttachmentSerializer
  has_many :product_variants, serializer: REST::Product::ProductVariantSerializer

  def id
    object.id.to_s
  end

  def account_id
    object.account_id.to_s
  end

  # def location
  #   parse_wkt(object.location) if object.location
  # end

  # def parse_wkt(location)
  #   point = RGeo::Geographic.spherical_factory(srid: 4326).parse_wkt(location.to_s)
  #   {
  #     'lat': point.latitude,
  #     'lng': point.longitude,
  #   }
  # end
end
