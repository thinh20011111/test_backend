# frozen_string_literal: true

class REST::GroupAccountForAdminSerializer < ActiveModel::Serializer
  attributes :created_at, :updated_at, :role, :owner
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :added_by, serializer: REST::Lightweight::AccountSerializer
  # belongs_to :event, serializer: REST::Event::EventSerializer

  def owner
    object.account_id == object.group.account_id
  end
end
