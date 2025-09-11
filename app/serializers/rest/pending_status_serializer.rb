# frozen_string_literal: true

class REST::PendingStatusSerializer < ActiveModel::Serializer
  attributes :id, :created_at, :backdated_time, :backdated_timestamp, :in_reply_to_id, :in_reply_to_account_id, :share_product_or_course,
             :sensitive, :spoiler_text, :visibility, :language, :post_type, :share_status_account_id, :share_status_page_id,
             :replies_count, :commenters_count, :reblogers_count, :off_comment, :reblogs_count, :post_category_id,
             :favourites_count, :reactions, :replies_total, :score, :hidden, :processing, :view_3s, :source_deleted

  attribute :content, unless: :source_requested?
  attribute :text, if: :source_requested?
  attribute :card
  attribute :account_relationships

  belongs_to :reblog, serializer: REST::ReblogSerializer
  # belongs_to :application, if: :show_application?
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :status_background, serializer: REST::StatusBackgroundSerializer
  belongs_to :status_activity, serializer: REST::StatusActivitySerializer
  belongs_to :tagable_page, serializer: REST::Lightweight::LitePageSerializer
  belongs_to :place, serializer: REST::Lightweight::PageSerializer
  belongs_to :group, serializer: REST::Lightweight::GroupSerializer
  belongs_to :page_owner, serializer: REST::Lightweight::LitePageSerializer

  belongs_to :album, serializer: REST::Lightweight::AlbumSerializer
  belongs_to :event, serializer: REST::Lightweight::EventSerializer
  belongs_to :project, serializer: REST::Lightweight::ProjectSerializer
  belongs_to :series, serializer: REST::SeriesSerializer

  belongs_to :shared_event, serializer: REST::Lightweight::EventSerializer
  belongs_to :shared_project, serializer: REST::Lightweight::ProjectSerializer
  belongs_to :shared_recruit, serializer: REST::Lightweight::RecruitSerializer
  belongs_to :shared_music, serializer: REST::Lightweight::LiteMusicSerializer
  belongs_to :shared_page, serializer: REST::Lightweight::PageSerializer, unless: ->(object) { object.object.shared_page_id.nil? }
  belongs_to :shared_group, serializer: REST::Lightweight::GroupSerializer, unless: ->(object) { object.object.shared_group_id.nil? }

  belongs_to :target_account, serializer: REST::Lightweight::NameAccountSerializer, if: :should_serialize_target_account?

  has_many :media_attachments, serializer: REST::Lightweight::MediaAttachmentSerializer
  has_many :mentions
  has_many :tags

  # has_many :emojis, serializer: REST::CustomEmojiSerializer
  has_many :status_tag_with_includes, key: :status_tags, serializer: REST::StatusTagSerializer, account_relationships: -> { instance_options[:account_relationships] }

  # has_one :preview_card, key: :card, serializer: REST::PreviewCardSerializer, if: :preview_card?
  has_one :preloadable_poll, key: :poll, serializer: REST::PollSerializer, unless: ->(object) { object.object.poll_id.nil? }

  has_one :status_question, serializer: REST::StatusQuestionSerializer, unless: ->(object) { object.object.status_question_id.nil? }
  has_one :status_target, serializer: REST::StatusTargetSerializer, unless: ->(object) { object.object.status_target_id.nil? }

  def id
    object.id.to_s
  end

  def in_reply_to_id
    object.in_reply_to_id&.to_s
  end

  def in_reply_to_account_id
    object.in_reply_to_account_id&.to_s
  end

  def current_user?
    !current_user.nil?
  end

  def show_application?
    object.account.user_shows_application? || (current_user? && current_user.account_id == object.account_id)
  end

  def card
    extrabody = if object.extra_body.instance_of?(String)
                  JSON.parse(object.extra_body).presence
                else
                  object.extra_body.presence
                end
    if extrabody && (extrabody['url']&.include?('giphy.gif') || extrabody['link']&.include?('giphy.gif'))
      extrabody['provider_name'] = :GIPHY
    end
    extrabody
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

  def should_serialize_target_account?
    object.target_account_id.to_s != object.account_id.to_s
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

  # def favourited
  #   if instance_options && instance_options[:relationships]
  #     instance_options[:relationships].favourites_map[object.id] || false
  #   else
  #     current_user.account.favourited?(object)
  #   end
  # end

  # def viewer_reaction
  #   if instance_options && instance_options[:relationships]
  #     instance_options[:relationships].reactions_map[object.id] || nil
  #   else
  #     current_user.account.viewer_reaction?(object)
  #   end
  # end

  # def reblogged
  #   if instance_options && instance_options[:relationships]
  #     instance_options[:relationships].reblogs_map[object.id] || false
  #   else
  #     current_user.account.reblogged?(object)
  #   end
  # end

  # def muted
  #   if instance_options && instance_options[:relationships]
  #     instance_options[:relationships].mutes_map[object.conversation_id] || false
  #   else
  #     current_user.account.muting_conversation?(object.conversation)
  #   end
  # end

  # def bookmarked
  #   if instance_options && instance_options[:relationships]
  #     instance_options[:relationships].bookmarks_map[object.id] || false
  #   else
  #     current_user.account.bookmarked?(object)
  #   end
  # end

  # def pinned
  #   if instance_options && instance_options[:relationships]
  #     instance_options[:relationships].pins_map[object.id] || false
  #   else
  #     current_user.account.pinned?(object)
  #   end
  # end

  # def pinnable?
  #   current_user? &&
  #     current_user.account_id == object.account_id &&
  #     !object.reblog? &&
  #     %w(public friend).include?(object.visibility)
  # end

  def source_requested?
    instance_options[:source_requested]
  end

  def ordered_mentions
    object.active_mentions.to_a.sort_by(&:id)
  end

  def account_relationships
    if current_user[:account_id] == object[:id]
      {
        following: false,
        blocking: false,
        blocked_by: false,
      }
    else
      {
        following: instance_options[:account_relationships].following[object.account_id] ? true : false,
        blocking: !instance_options[:account_relationships].blocking[object.account_id].nil? || !instance_options[:account_relationships].blocking[object.share_status_account_id].nil?,
        blocked_by: !instance_options[:account_relationships].blocked_by[object.account_id].nil? || !instance_options[:account_relationships].blocked_by[object.share_status_account_id].nil?,
      }
    end
  end

  def with_account_relationships?
    !instance_options[:account_relationships].nil?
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

    def url
      ActivityPub::TagManager.instance.url_for(object.account)
    end

    def acct
      object.account.pretty_acct
    end

    def display_name
      object.account.display_name
    end
  end

  class TagSerializer < ActiveModel::Serializer
    include RoutingHelper

    attributes :name, :url

    def url
      tag_url(object)
    end
  end
end
