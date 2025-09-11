# frozen_string_literal: true

class REST::Page::PageInvitationSerializer < ActiveModel::Serializer
  attributes :created_at, :status, :role
  belongs_to :account, serializer: REST::AccountSerializer
  belongs_to :target_account, serializer: REST::AccountSerializer
  belongs_to :page, serializer: REST::Page::PageSerializer
end
