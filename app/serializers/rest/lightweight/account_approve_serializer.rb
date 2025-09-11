# frozen_string_literal: true

class REST::Lightweight::AccountApproveSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :username, :display_name, :avatar_static, :gender, :earn_money, :certified, :identity_verification, :locked, :count_report

  has_one :avatar_media, serializer: REST::Lightweight::MediaAttachmentWithoutStatusSerializer
  has_one :banner, serializer: REST::Lightweight::MediaAttachmentWithoutStatusSerializer

  def id
    object.id.to_s
  end

  def avatar_static
    full_asset_url(object.avatar.default_url)
  end

  delegate :display_name, to: :object
end
