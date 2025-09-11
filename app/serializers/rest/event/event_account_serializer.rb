# frozen_string_literal: true

class REST::Event::EventAccountSerializer < ActiveModel::Serializer
  attributes :created_at, :updated_at, :status, :id
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :added_by, serializer: REST::Lightweight::AccountSerializer
  # belongs_to :event, serializer: REST::Event::EventSerializer

  def id
    object.id.to_s
  end
end
