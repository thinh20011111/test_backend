# frozen_string_literal: true

class REST::PlaceSerializer < ActiveModel::Serializer
  attributes :id, :business_status, :formatted_address, :icon, :icon_background_color, :icon_mask_base_uri, :name,
             :permanently_closed, :photos, :place_id, :plus_code, :rating, :reference, :types, :user_ratings_total,
             :location, :northeast, :southwest, :account_id, :postal_code, :country_code, :rank, :total_score, :phone,
             :website, :state, :city, :street
  # def location
  #   parse_wkt(object.location) if object.location
  # end

  # def northeast
  #   parse_wkt(object.northeast) if object.northeast
  # end

  # def southwest
  #   parse_wkt(object.southwest) if object.southwest
  # end
  private

  # def parse_wkt(location)
  #   point = RGeo::Geographic.spherical_factory(srid: 4326).parse_wkt(location.to_s)
  #   [
  #     'lat': point.latitude,
  #     'lng': point.longitude,
  #   ]
  # end
end
