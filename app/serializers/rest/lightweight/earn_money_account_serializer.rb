# frozen_string_literal: true

class REST::Lightweight::EarnMoneyAccountSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :username, :display_name, :avatar_static, :gender, :earn_money, :certified, :identity_verification, :locked,
             :count_report, :birth_date, :birth_month, :birth_year, :followers_count, :created_at, :updated_at
  attribute :relationships, if: :with_friendship_status?
  has_one :avatar_media, serializer: REST::Lightweight::MediaAttachmentWithoutStatusSerializer

  def id
    object.id.to_s
  end

  def birth_date
    object.account_general_information.birth_date
  end

  def birth_month
    object.account_general_information.birth_month
  end

  def birth_year
    object.account_general_information.birth_year
  end

  def followers_count
    object.account_stat.followers_count
  end

  def avatar_static
    full_asset_url(object.avatar.default_url)
  end

  def display_name
    object.display_name
  end

  def with_friendship_status?
    !instance_options[:account_relationships].nil?
  end

  def relationships
    if current_user[:account_id] == object[:id]
      nil
    else
      {
        following: following,
        friendship_status: friendship_status,
        mutual_friend_count: mutual_friend_count,
      }
    end
  end

  def following
    instance_options[:account_relationships].following[object.id] ? true : false
  end

  def friendship_status
    if instance_options[:account_relationships].outgoing_request[object.id]
      'OUTGOING_REQUEST'
    elsif instance_options[:account_relationships].incoming_request[object.id]
      'INCOMING_REQUEST'
    elsif instance_options[:account_relationships].friend[object.id]
      'ARE_FRIENDS'
    else
      'CAN_REQUEST'
    end
  end

  def mutual_friend_count
    instance_options[:account_relationships].mutual_friend_count[object.id]
  end
end
