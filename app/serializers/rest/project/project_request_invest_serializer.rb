# frozen_string_literal: true

class REST::Project::ProjectRequestInvestSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :name, :company, :address, :email, :phone_number, :amount,
             :share, :status

  belongs_to :project, serializer: REST::Project::ProjectSerializer
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :account_approve, serializer: REST::Lightweight::AccountApproveSerializer

  def instance_options?
    !instance_options[:project_relationships].nil? && instance_options[:project_relationships].instance_of?(ProjectRelationshipsPresenter)
  end
end
