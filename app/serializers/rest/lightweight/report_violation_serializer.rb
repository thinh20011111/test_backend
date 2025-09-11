# frozen_string_literal: true

class REST::Lightweight::ReportViolationSerializer < ActiveModel::Serializer
    include RoutingHelper
  
    attributes :id, :note, :note_admin, :updated_at
end