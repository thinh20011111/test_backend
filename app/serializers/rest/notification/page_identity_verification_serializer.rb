# frozen_string_literal: true

class REST::Notification::PageIdentityVerificationSerializer < ActiveModel::Serializer

  attributes :id
  belongs_to :page, serializer: REST::Lightweight::PageSerializer

  def id
    object.id.to_s
  end


end
