# frozen_string_literal: true

class Api::V1::GroupTypesController < Api::BaseController
  def index
    data = ActiveModelSerializers::SerializableResource.new(GroupType.all, each_serializer: REST::GroupTypesSerializer)
    render json: data.to_json, content_type: 'application/json'
  end
end
