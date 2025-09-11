# frozen_string_literal: true

class REST::Product::ProductInvitationSerializer < ActiveModel::Serializer
  attributes :created_at, :status
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :target_account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :product, serializer: REST::Product::ProductSearchSerializer
end
