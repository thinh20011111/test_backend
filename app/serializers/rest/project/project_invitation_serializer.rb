# frozen_string_literal: true

class REST::Project::ProjectInvitationSerializer < ActiveModel::Serializer
  attributes :created_at, :status
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :target_account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :project, serializer: REST::Project::ProjectSerializer
end
