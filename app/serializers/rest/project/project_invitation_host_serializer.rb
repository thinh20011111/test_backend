# frozen_string_literal: true

class REST::Project::ProjectInvitationHostSerializer < ActiveModel::Serializer
  attributes :created_at, :status
  belongs_to :target_account, serializer: REST::AccountSerializer
  belongs_to :account, serializer: REST::AccountSerializer
  belongs_to :project, serializer: REST::Project::ProjectSerializer
end
