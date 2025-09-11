# frozen_string_literal: true

class REST::AccountMomentSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :username, :display_name, :avatar_static, :certified, :earn_money

  has_one :avatar_media, serializer: REST::Lightweight::MediaAttachmentWithoutStatusSerializer

  def id
    object.id.to_s
  end

  def avatar_static
    full_asset_url(object.avatar.default_url)
  end

  def display_name
    object.display_name
  end
end
