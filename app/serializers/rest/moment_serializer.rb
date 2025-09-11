# frozen_string_literal: true

class REST::MomentSerializer < ActiveModel::Serializer
  attributes :id, :created_at, :backdated_time, :in_reply_to_id, :in_reply_to_account_id,
             :sensitive, :spoiler_text, :visibility, :language, :post_type,
             :replies_count, :reblogs_count, :replies_total,
             :favourites_count, :reactions, :replies_total, :score, :hidden, :notify, :processing, :view_3s

  attribute :comment_moderation, if: :in_user_page_or_page?
  attribute :viewer_reaction, if: :current_user?
  attribute :content, unless: :source_requested?
  attribute :text, if: :source_requested?
  attribute :bookmarked
  attribute :off_comment

  has_many :media_attachments, serializer: REST::Lightweight::MediaAttachmentSerializer
  # has_many :ordered_mentions, key: :mentions
  has_many :tags
  has_many :status_tags, serializer: REST::StatusTagSerializer

  belongs_to :account, serializer: REST::AccountMomentSerializer
  belongs_to :group, serializer: REST::GroupMomentSerializer, if: :in_page_or_group?
  belongs_to :page, serializer: REST::Lightweight::LitePageSerializer, if: :in_page_or_group?

  attribute :account_relationships, if: :with_friendship_status?

  def with_friendship_status?
    !instance_options[:account_relationships].nil?
  end

  def bookmarked
    if instance_options && instance_options[:relationships]
      instance_options[:relationships].bookmarks_map[object.id] || false
    else
      current_user&.account&.page_bookmarked?(object)
    end
  end

  def account_relationships
    if current_user[:account_id] == object[:id]
      nil
    else
      {
        following: instance_options[:account_relationships].following[object.account_id] ? true : false,
      }
    end
  end

  def id
    object.id.to_s
  end

  def without_replies?
    !instance_options[:without_replies].nil? || instance_options[:without_replies]
  end

  def score
    object.score ? object.score.to_s : object.id.to_s
  end

  def in_reply_to_id
    object.in_reply_to_id&.to_s
  end

  # def in_reply_to_parent_id
  #   object&.thread&.in_reply_to_id&.to_s
  # end

  def in_reply_to_account_id
    object.in_reply_to_account_id&.to_s
  end

  def current_user?
    !current_user.nil?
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

  def viewer_reaction
    if instance_options && instance_options[:status_relationships]
      instance_options[:status_relationships].reactions_map[object.id] || nil
    else
      current_user.account.viewer_reaction?(object)
    end
  end

  def notify
    if instance_options && instance_options[:status_relationships]
      instance_options[:status_relationships].notifications_map[object.id.to_s] || false
    else
      false
    end
  end

  def source_requested?
    instance_options[:source_requested]
  end

  # def ordered_mentions
  #   object.active_mentions.to_a.sort_by(&:id)
  # end

  def in_page_or_group?
    object.page_id || object.group_id
  end

  def in_user_page_or_page?
    object.group_id.nil? && object.event_id.nil?
  end

  def off_comment
    object.off_comment?(current_user&.account) if current_user&.account
  end

  # class MentionSerializer < ActiveModel::Serializer
  #   attributes :id, :display_name, :mentions_status

  #   def id
  #     object.account_id.to_s
  #   end

  #   def display_name
  #     object.account_display_name
  #   end
  # end

  class TagSerializer < ActiveModel::Serializer
    include RoutingHelper

    attributes :name, :url

    def url
      tag_url(object)
    end
  end
end
