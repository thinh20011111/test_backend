# frozen_string_literal: true

class REST::Project::ProjectFollowerSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :project_id, :created_at, :updated_at
  belongs_to :account, serializer: REST::AccountSerializer
end