# frozen_string_literal: true

class REST::Page::PageInvitationFollowSerializer < ActiveModel::Serializer
  attributes :created_at, :invitation_type, :status
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :target_account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :page, serializer: REST::Lightweight::PageSerializer
end
