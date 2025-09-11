# frozen_string_literal: true

class REST::Lightweight::ComplainSerializer < ActiveModel::Serializer
    include RoutingHelper
  
    attributes :id, :note, :note_admin, :status, :updated_at

    def id
      object.id.to_s
    end
end