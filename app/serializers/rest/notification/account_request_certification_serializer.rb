# frozen_string_literal: true

class REST::Notification::AccountRequestCertificationSerializer < ActiveModel::Serializer

  attributes :id, :status, :note

  def id
    object.id.to_s
  end


end
