# frozen_string_literal: true

class REST::GroupInvitationSerializer < ActiveModel::Serializer
  attributes :created_at, :role, :id, :status
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :target_account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :group, serializer: REST::Lightweight::GroupSerializer
end
