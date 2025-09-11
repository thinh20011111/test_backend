# frozen_string_literal: true

class REST::ReportedStatusSerializer < ActiveModel::Serializer
  attributes :category
  belongs_to :account, serializer: REST::AccountSerializer
  belongs_to :status, serializer: REST::StatusSerializer
end
