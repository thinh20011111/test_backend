# frozen_string_literal: true

class REST::BackerSerializer < ActiveModel::Serializer
  attributes :id, :donate_value, :detail_type, :created_at, :updated_at

  belongs_to :account, serializer: REST::AccountSerializer

  def id
    object.id.to_s
  end
end
