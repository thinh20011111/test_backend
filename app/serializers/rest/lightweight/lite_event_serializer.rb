# frozen_string_literal: true

class REST::Lightweight::LiteEventSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :title, :visibility, :status

  def id
    object.id.to_s
  end
end
