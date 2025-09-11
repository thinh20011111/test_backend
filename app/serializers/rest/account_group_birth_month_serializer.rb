# frozen_string_literal: true

class REST::AccountGroupBirthMonthSerializer < ActiveModel::Serializer
  include RoutingHelper
  attributes :id, :display_name, :show_url, :birth_date, :birth_month, :birth_year, :followers_count

  def show_url
    if object.avatar_media.present?
      object.avatar_media&.show_url || url
    end
  end

  def id
    object.id.to_s
  end

  def url
    if object.avatar_media.not_processed?
      nil
    elsif object.avatar_media.needs_redownload?
      media_proxy_url(object.avatar_media.id, :original)
    else
      full_asset_url(object.avatar_media.file.url(:original))
    end
  end
end
