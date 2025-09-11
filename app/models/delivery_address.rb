# == Schema Information
#
# Table name: delivery_addresses
#
#  id               :bigint(8)        not null, primary key
#  account_id       :bigint(8)
#  name             :string           not null
#  phone_number     :string           not null
#  addresses        :string
#  detail_addresses :string
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  address_type     :string
#  address_default  :boolean
#  province_id      :bigint(8)
#  district_id      :bigint(8)
#  ward_id          :bigint(8)
#  location         :jsonb
#

#
class DeliveryAddress < ApplicationRecord
  belongs_to :account
  belongs_to :province
  belongs_to :district
  belongs_to :ward
  has_many :order
  include Paginable
  NUMBER_REGEX = /\d[0-9]\)*\z/
  validates :phone_number, format: { with: NUMBER_REGEX, allow_blank: true }, length: { maximum: 15, minimum: 10 }, if: -> { will_save_change_to_phone_number? }
  enum address_type: {
    home: 'home',
    office: 'office',
  }
  # before_save :set_field_geometry, if: :will_save_change_to_location?

  # def set_field_geometry
  #   field_points = [:location]
  #   field_points.each do |field|
  #     self[field] = if !self[field].nil? && self[field].is_a?(Hash) && self[field][:lat] && self[field][:lng]
  #                     RGeo::Geographic.spherical_factory(srid: 4326).point(self[field][:lng], self[field][:lat])
  #                   end
  #   end
  # end
end
