# frozen_string_literal: true

class REST::RelationshipCurrentAccountSerializer < ActiveModel::Serializer
  attributes :id, :username, :acct, :display_name, :locked, :bot, :discoverable, :group, :created_at,
             :note, :followers_count, :following_count, :statuses_count, :last_status_at, :friends_count, :relationships,
             :allow_post_status, :certified, :identity_verification, :avatar_static, :moments_count

  has_one :banner, serializer: REST::Lightweight::BannerMediaSerializer
  has_one :avatar_media, serializer: REST::Lightweight::AvatarMediaSerializer
  belongs_to :account_setting, serializer: REST::AccountSettingSerializer

  def allow_post_status
    current_user[:account_id] == object[:id] || object.account_setting&.allow_post_status == 'friend' && current_user.account.friends?(object)
  end

  def avatar_static
    full_asset_url(object.avatar.default_url)
  end

  def relationships
    if current_user[:account_id] == object[:id]
      nil
    else
      {
        following: following,
        showing_reblogs: showing_reblogs,
        notifying: notifying,
        followed_by: followed_by,
        blocking: blocking,
        blocked_by: blocked_by,
        muting: muting,
        muting_notifications: muting_notifications,
        requested: requested,
        domain_blocking: domain_blocking,
        endorsed: endorsed,
        friendship_status: friendship_status,
        mutual_friend_count: mutual_friend_count,
      }
    end
  end

  def following
    instance_options[:relationships].following[object.id] ? true : false
  end

  def showing_reblogs
    (instance_options[:relationships].following[object.id] || {})[:reblogs] ||
      (instance_options[:relationships].requested[object.id] || {})[:reblogs] ||
      false
  end

  def notifying
    (instance_options[:relationships].following[object.id] || {})[:notify] ||
      (instance_options[:relationships].requested[object.id] || {})[:notify] ||
      false
  end

  def followed_by
    instance_options[:relationships].followed_by[object.id] || false
  end

  def blocking
    instance_options[:relationships].blocking[object.id] || false
  end

  def blocked_by
    instance_options[:relationships].blocked_by[object.id] || false
  end

  def muting
    instance_options[:relationships].muting[object.id] ? true : false
  end

  def muting_notifications
    (instance_options[:relationships].muting[object.id] || {})[:notifications] || false
  end

  def requested
    instance_options[:relationships].requested[object.id] ? true : false
  end

  def domain_blocking
    instance_options[:relationships].domain_blocking[object.id] || false
  end

  def endorsed
    instance_options[:relationships].endorsed[object.id] || false
  end

  def friendship_status
    if instance_options[:relationships].outgoing_request[object.id]
      'OUTGOING_REQUEST'
    elsif instance_options[:relationships].incoming_request[object.id]
      'INCOMING_REQUEST'
    elsif instance_options[:relationships].friend[object.id]
      'ARE_FRIENDS'
    else
      'CAN_REQUEST'
    end
  end

  def mutual_friend_count
    instance_options[:relationships].mutual_friend_count[object.id]
  end

  include RoutingHelper

  # has_one :moved_to_account, key: :moved, serializer: REST::AccountSerializer, if: :moved_and_not_nested?

  attribute :suspended, if: :suspended?

  class FieldSerializer < ActiveModel::Serializer
    attributes :name, :value, :verified_at

    def value
      Formatter.instance.format_field(object.account, object.value)
    end
  end

  has_many :fields

  def id
    object.id.to_s
  end

  def acct
    object.pretty_acct
  end

  def note
    object.suspended? ? '' : Formatter.instance.simplified_format(object)
  end

  def url
    ActivityPub::TagManager.instance.url_for(object)
  end

  # def avatar
  #   full_asset_url(object.suspended? ? object.avatar.default_url : object.avatar_original_url)
  # end

  # def avatar_static
  #   full_asset_url(object.suspended? ? object.avatar.default_url : object.avatar_static_url)
  # end

  # def header
  #   full_asset_url(object.suspended? ? object.header.default_url : object.header_original_url)
  # end

  # def header_static
  #   full_asset_url(object.suspended? ? object.header.default_url : object.header_static_url)
  # end

  def created_at
    object.created_at.midnight.as_json
  end

  def last_status_at
    object.last_status_at&.to_date&.iso8601
  end

  def locked
    object.suspended? ? false : object.locked
  end

  def bot
    object.suspended? ? false : object.bot
  end

  def discoverable
    object.suspended? ? false : object.discoverable
  end

  def emojis
    object.suspended? ? [] : object.emojis
  end

  def fields
    object.suspended? ? [] : object.fields
  end

  def suspended
    object.suspended?
  end

  delegate :suspended?, to: :object

  # def moved_and_not_nested?
  #   object.moved? && object.moved_to_account.moved_to_account_id.nil?
  # end
end
