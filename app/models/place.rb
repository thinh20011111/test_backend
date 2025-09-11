# == Schema Information
#
# Table name: places
#
#  id                    :bigint(8)        not null, primary key
#  business_status       :string
#  formatted_address     :string
#  icon                  :string
#  icon_background_color :string
#  icon_mask_base_uri    :string
#  name                  :string
#  permanently_closed    :boolean          default(TRUE), not null
#  photos                :jsonb
#  place_id              :string
#  plus_code             :jsonb
#  rating                :float
#  reference             :string
#  types                 :jsonb
#  user_ratings_total    :string
#  account_id            :bigint(8)
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  postal_code           :string
#  payload               :jsonb
#  country_code          :string
#  rank                  :integer
#  total_score           :float
#  phone                 :string
#  website               :string
#  state                 :string
#  city                  :string
#  street                :string
#  location              :jsonb
#  northeast             :jsonb
#  southwest             :jsonb
#
class Place < ApplicationRecord
  include PgSearch::Model
  pg_search_scope :search_by_keyword, against: [:name, :formatted_address], using: {
    tsearch: { prefix: true },
  }
  # before_save :set_field_geometry
  belongs_to :account
  has_many :statuses, class_name: 'Status'

  validates :location, presence: true

  # def set_field_geometry
  #   field_points = [:location, :northeast, :southwest]
  #   field_points.each do |field|
  #     next unless changed.include?(field.to_s)
  #     if !self[field].nil? && self[field][:lat] && self[field][:lng]
  #       self[field] = RGeo::Geographic.spherical_factory(srid: 4326).point(self[field][:lng], self[field][:lat])
  #     end
  #   end
  # end
end
