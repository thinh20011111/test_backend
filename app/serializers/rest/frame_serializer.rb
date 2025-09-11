# frozen_string_literal: true

class REST::FrameSerializer < ActiveModel::Serializer
  attributes :id, :name, :url
end
