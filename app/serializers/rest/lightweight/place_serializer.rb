# frozen_string_literal: true

class REST::Lightweight::PlaceSerializer < ActiveModel::Serializer
  attributes :id, :title
end
