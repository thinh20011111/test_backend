# frozen_string_literal: true

class REST::StatusMediaSerializer < ActiveModel::Serializer
  attributes :id, :created_at, :in_reply_to_id, :in_reply_to_account_id,
             :sensitive, :spoiler_text, :visibility, :language,
             :replies_count, :reblogs_count, :view_3s, :replies_total,
             :favourites_count, :reactions, :in_reply_to_parent_id, :post_type

  attribute :favourited, if: :current_user?
  attribute :viewer_reaction, if: :current_user?
  attribute :bookmarked, if: :current_user?
  attribute :notify, if: :current_user?

  attribute :comment_moderation, if: :show_comment_moderation?
  attribute :off_comment, if: :instance_status?

  attribute :content, unless: :source_requested?
  attribute :text, if: :source_requested?
  attribute :group_account_relationship, if: :instance_options?
  belongs_to :account, serializer: REST::AccountSerializer
  belongs_to :page, serializer: REST::Page::PageSerializer
  belongs_to :group, serializer: REST::GroupSerializer
  belongs_to :event, serializer: REST::Event::EventSerializer
  belongs_to :page_owner, serializer: REST::Page::PageSerializer
  belongs_to :place, serializer: REST::Lightweight::PlaceSerializer
  belongs_to :status_activity, serializer: REST::StatusActivitySerializer

  has_many :ordered_mentions, key: :mentions
  has_many :status_media_array, key: :media_attachments, serializer: REST::MediaAttachmentSerializer

  has_many :emojis, serializer: REST::CustomEmojiSerializer

  has_one :preview_card, key: :card, serializer: REST::PreviewCardSerializer

  def id
    object.id.to_s
  end

  def in_reply_to_id
    object.in_reply_to_id&.to_s
  end

  def in_reply_to_parent_id
    object&.thread&.in_reply_to_id&.to_s
  end

  def in_reply_to_account_id
    object.in_reply_to_account_id&.to_s
  end

  def current_user?
    !current_user.nil?
  end

  def bookmarked
    if instance_options && instance_options[:status_relationships]
      instance_options[:status_relationships].bookmarks_map[object.id] || false
    else
      current_user.account.bookmarked?(object)
    end
  end

  def visibility
    # This visibility is masked behind "private"
    # to avoid API changes because there are no
    # UX differences
    if object.limited_visibility?
      'private'
    else
      object.visibility
    end
  end

  def sensitive
    if current_user? && current_user.account_id == object.account_id
      object.sensitive
    else
      object.account.sensitized? || object.sensitive
    end
  end

  def uri
    ActivityPub::TagManager.instance.uri_for(object)
  end

  # def content
  #   Formatter.instance.format(object)
  # end

  def url
    ActivityPub::TagManager.instance.url_for(object)
  end

  def notify
    if instance_options && instance_options[:status_relationships]
      instance_options[:status_relationships].notifications_map[object.id] || false
    else
      false
    end
  end

  def favourited
    if instance_options && instance_options[:relationships]
      instance_options[:relationships].favourites_map[object.id] || false
    else
      current_user.account.favourited?(object)
    end
  end

  def viewer_reaction
    if instance_options && instance_options[:relationships]
      instance_options[:relationships].reactions_map[object.id] || nil
    else
      current_user.account.viewer_reaction?(object)
    end
  end

  def source_requested?
    instance_options[:source_requested]
  end

  def ordered_mentions
    object.active_mentions.to_a.sort_by(&:id)
  end

  def group_account_relationship
    {
      member: !instance_options[:group_account_relationships].member_map[object.account_id].nil?,
      admin: !instance_options[:group_account_relationships].admin_map[object.account_id].nil?,
      moderator: !instance_options[:group_account_relationships].moderator_map[object.account_id].nil?,
    }
  end

  def off_comment
    instance_options[:parent_status].off_comment?(current_user&.account, instance_options[:page_owner_id], instance_options[:page_relationships], instance_options[:account_relationships]) if defined?(current_user) && current_user&.account
  end

  def instance_options?
    !instance_options[:group_account_relationships].nil? && instance_options[:group_account_relationships].instance_of?(GroupAccountRelationshipsPresenter)
  end

  def instance_status?
    !instance_options[:parent_status].nil?
  end

  def show_comment_moderation?
    instance_status? && object.group.nil? && object.event.nil?
  end

  def comment_moderation
    instance_options[:parent_status].comment_moderation
  end

  class ApplicationSerializer < ActiveModel::Serializer
    attributes :name, :website
  end

  class MentionSerializer < ActiveModel::Serializer
    attributes :id, :username, :url, :acct, :display_name

    def id
      object.account_id.to_s
    end

    def username
      object.account_username
    end

    def display_name
      object.account_display_name
    end

    def url
      ActivityPub::TagManager.instance.url_for(object.account)
    end

    def acct
      object.account.pretty_acct
    end
  end
end
