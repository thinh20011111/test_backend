# frozen_string_literal: true

class REST::Event::EventInvitationHostSerializer < ActiveModel::Serializer
  attributes :created_at, :status
  belongs_to :target_account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :event, serializer: REST::Event::EventSerializer
end
