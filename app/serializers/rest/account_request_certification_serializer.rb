# frozen_string_literal: true

class REST::AccountRequestCertificationSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :description, :created_at, :updated_at, :status

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :staff, serializer: REST::Lightweight::AccountSerializer
  belongs_to :account_approve, serializer: REST::Lightweight::AccountApproveSerializer
  
end
