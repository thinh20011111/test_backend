# frozen_string_literal: true

class REST::ProvinceSerializer < ActiveModel::Serializer
  attributes :id, :province_id, :province_name

  # def center_point
  #   parse_wkt(object.center_point)
  # end

  private

  # def parse_wkt(location)
  #   point = RGeo::Geographic.spherical_factory(srid: 4326).parse_wkt(location.to_s)
  #   {
  #     'lat': point.latitude,
  #     'lng': point.longitude,
  #   }
  # end
end
