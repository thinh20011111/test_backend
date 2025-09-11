# frozen_string_literal: true

class REST::GroupAccountSerializer < ActiveModel::Serializer
  attributes :created_at, :updated_at, :role, :owner
  attributes :statistics
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer

  def owner
    object.account_id == object.group.account_id
  end

  def statistics
    instance_options[:statistics]
  end
end
