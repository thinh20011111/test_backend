# frozen_string_literal: true

class REST::WardSerializer < ActiveModel::Serializer
  attributes :id, :ward_code, :ward_name
end
