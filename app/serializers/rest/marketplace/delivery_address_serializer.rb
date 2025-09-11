# frozen_string_literal: true

class REST::Marketplace::DeliveryAddressSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :name, :phone_number, :addresses, :detail_addresses, :address_type, :address_default, :location

  belongs_to :province, serializer: REST::ProvinceSerializer
  belongs_to :district, serializer: REST::DistrictSerializer
  belongs_to :ward, serializer: REST::WardSerializer

  def id
    object.id.to_s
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
