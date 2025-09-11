# frozen_string_literal: true

class REST::Notification::IdentityVerificationSerializer < ActiveModel::Serializer

  attributes :id
  belongs_to :account, serializer: REST::AccountSerializer

  def id
    object.id.to_s
  end


end
