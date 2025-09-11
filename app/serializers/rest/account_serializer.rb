# frozen_string_literal: true

class REST::AccountSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :username, :acct, :display_name, :locked, :bot, :discoverable, :group, :created_at, :earn_money, :gender,
             :note, :followers_count, :following_count, :statuses_count, :last_status_at, :friends_count, :theme, :identity_verification, :avatar_static,
             :created_at, :updated_at, :moments_count, :certified, :first_update_profile, :reset_password_required, :admin, :moderator, :partner_roll
  attribute :relationships, if: :with_friendship_status?

  has_one :moved_to_account, key: :moved, serializer: REST::AccountSerializer, if: :moved_and_not_nested?

  has_many :emojis, serializer: REST::CustomEmojiSerializer

  has_one :banner, serializer: REST::MediaAttachmentSerializer
  has_one :avatar_media, serializer: REST::MediaAttachmentSerializer
  has_one :status_identity_verification, serializer: REST::StatusIdentityVerificationSerializer
  has_one :status_earn_money, serializer: REST::StatusEarnMoneySerializer

  attribute :suspended, if: :suspended?
  attribute :suspended_at, if: :suspended?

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

  def admin
    object.user.admin
  end

  def moderator
    object.user.moderator
  end

  def partner_roll
    object.user.partner_roll
  end

  def note
    object.suspended? ? '' : Formatter.instance.simplified_format(object)
  end

  def url
    ActivityPub::TagManager.instance.url_for(object)
  end

  def email
    object.user_email
  end

  # def avatar
  #   full_asset_url(object.suspended? ? object.avatar.default_url : object.avatar_original_url)
  # end

  def avatar_static
    full_asset_url(object.avatar.default_url)
  end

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

  delegate :display_name, to: :object

  def locked
    object.suspended? ? false : object.locked
  end

  def bot
    object.suspended? ? false : object.bot
  end

  def discoverable
    object.suspended? ? false : object.discoverable
  end

  def moved_to_account
    object.suspended? ? nil : object.moved_to_account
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

  def with_friendship_status?
    !instance_options[:account_relationships].nil?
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
    instance_options[:account_relationships].following[object.id] ? true : false
  end

  def showing_reblogs
    (instance_options[:account_relationships].following[object.id] || {})[:reblogs] ||
      (instance_options[:account_relationships].requested[object.id] || {})[:reblogs] ||
      false
  end

  def notifying
    (instance_options[:account_relationships].following[object.id] || {})[:notify] ||
      (instance_options[:account_relationships].requested[object.id] || {})[:notify] ||
      false
  end

  def followed_by
    instance_options[:account_relationships].followed_by[object.id] || false
  end

  def blocking
    instance_options[:account_relationships].blocking[object.id] || false
  end

  def blocked_by
    instance_options[:account_relationships].blocked_by[object.id] || false
  end

  def muting
    instance_options[:account_relationships].muting[object.id] ? true : false
  end

  def muting_notifications
    (instance_options[:account_relationships].muting[object.id] || {})[:notifications] || false
  end

  def requested
    instance_options[:account_relationships].requested[object.id] ? true : false
  end

  def domain_blocking
    instance_options[:account_relationships].domain_blocking[object.id] || false
  end

  def endorsed
    instance_options[:account_relationships].endorsed[object.id] || false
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

  delegate :suspended?, to: :object

  def moved_and_not_nested?
    object.moved? && object.moved_to_account.moved_to_account_id.nil?
  end
end
