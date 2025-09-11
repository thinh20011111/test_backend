# frozen_string_literal: true

class REST::Recruit::RecruitInvitationSerializer < ActiveModel::Serializer
  attributes :created_at, :status
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :target_account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :recruit, serializer: REST::Recruit::RecruitSerializer
end
