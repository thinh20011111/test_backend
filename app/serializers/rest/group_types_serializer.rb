# frozen_string_literal: true

class REST::GroupTypesSerializer < ActiveModel::Serializer
  attributes :id, :name, :description, :icon
  def id
    object.id.to_s
  end
end
