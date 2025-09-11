# frozen_string_literal: true

class REST::AccountBirthMonthSerializer < ActiveModel::Serializer
  include RoutingHelper
  attributes :id, :display_name, :username, :birth_date, :birth_month, :birth_year, :followers_count, :relationships
  has_one :avatar_media, serializer: REST::Lightweight::MediaAttachmentSerializer

  def id
    object.id.to_s
  end

  def relationships
    {
      mutual_friend_count: mutual_friend_count,
    }
  end

  def mutual_friend_count
    instance_options[:account_relationships].mutual_friend_count[object.id]
  end
end
