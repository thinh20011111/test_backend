# frozen_string_literal: true

class REST::DistrictSerializer < ActiveModel::Serializer
  attributes :id, :district_id, :district_name
end
