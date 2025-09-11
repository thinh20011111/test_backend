# frozen_string_literal: true

class REST::Page::PageAccountSerializer < ActiveModel::Serializer
  attributes :created_at, :updated_at, :role
  belongs_to :account, serializer: REST::AccountSerializer
  # belongs_to :added_by, serializer: REST::AccountSerializer, if: :group_admin_or_moderator?
  # belongs_to :event, serializer: REST::Event::EventSerializer
end
