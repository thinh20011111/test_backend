# frozen_string_literal: true

class REST::GroupRuleSerializer < ActiveModel::Serializer
  attributes :id, :title, :description, :position
  belongs_to :account, serializer: REST::AccountSerializer
end
