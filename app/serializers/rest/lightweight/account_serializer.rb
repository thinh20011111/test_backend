# frozen_string_literal: true

class REST::Lightweight::AccountSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :username, :display_name, :avatar_static, :gender, :earn_money, :certified, :identity_verification, :locked, :count_report
  attribute :relationships, if: :with_friendship_status?
  has_one :avatar_media, serializer: REST::Lightweight::MediaAttachmentWithoutStatusSerializer
  # has_one :banner, serializer: REST::Lightweight::MediaAttachmentSerializer
  def id
    object.id.to_s
  end

  def avatar_static
    object.link_avatar_url
  end

  delegate :display_name, to: :object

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
        blocking: blocking,
        blocked_by: blocked_by,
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

  def blocking
    instance_options[:account_relationships].blocking[object.id] || false
  end

  def blocked_by
    instance_options[:account_relationships].blocked_by[object.id] || false
  end
end
