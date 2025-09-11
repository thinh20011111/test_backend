# frozen_string_literal: true

class REST::BlockSerializer < ActiveModel::Serializer
  attributes :created_at, :id
  belongs_to :target_account, serializer: REST::AccountSerializer
end

