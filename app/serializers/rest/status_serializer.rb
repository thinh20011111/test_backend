# frozen_string_literal: true

class REST::StatusSerializer < ActiveModel::Serializer
  attributes :id, :created_at, :backdated_time, :backdated_timestamp, :in_reply_to_id, :in_reply_to_account_id, :share_product_or_course,
             :sensitive, :spoiler_text, :visibility, :language, :post_type, :share_status_account_id, :share_status_page_id,
             :replies_count, :commenters_count, :reblogers_count, :off_comment, :reblogs_count, :post_category_id, :not_show_reblogs,
             :favourites_count, :reactions, :replies_total, :score, :hidden, :notify, :processing, :view_3s, :source_deleted, :event_id, :project_id
  attribute :group_account_relationship, if: :instance_options?
  attribute :impressions, if: :page_admin_or_moderator?
  attribute :people_reached, if: :page_admin_or_moderator?
  attribute :engagement, if: :page_admin_or_moderator?
  attribute :link_clicks, if: :page_admin_or_moderator?
  attribute :view_3s
  attribute :view_60s, if: :page_admin_or_moderator?

  attribute :comment_moderation, if: :in_user_page_or_page?
  attribute :viewer_reaction, if: :current_user?
  attribute :reblogged, if: :current_user?
  # attribute :muted, if: :current_user?
  attribute :bookmarked, if: :current_user?
  attribute :pinned, if: :pinnable?

  attribute :content, unless: :source_requested?
  attribute :text, if: :source_requested?
  attribute :card
  attribute :in_reply_to_parent_id
  attribute :uuid
  attribute :account_relationships, if: :with_friendship_status?

  belongs_to :reblog, serializer: REST::ReblogSerializer, if: :show_reblogs?
  # belongs_to :application, if: :show_application?
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :status_background, serializer: REST::StatusBackgroundSerializer
  belongs_to :status_activity, serializer: REST::StatusActivitySerializer
  belongs_to :tagable_page, serializer: REST::Lightweight::LitePageSerializer
  belongs_to :place, serializer: REST::Lightweight::PageSerializer
  belongs_to :group, serializer: REST::Lightweight::GroupSerializer, if: :in_page_or_group?
  belongs_to :page, serializer: REST::Lightweight::LitePageSerializer, if: :in_page_or_group?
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
  has_many :replies, serializer: REST::CommentSerializer, unless: :without_replies?
  has_many :favourites, serializer: REST::FavouriteSerializer, unless: :without_favourites?

  # has_many :emojis, serializer: REST::CustomEmojiSerializer
  has_many :status_tag_with_includes, key: :status_tags, serializer: REST::StatusTagSerializer, account_relationships: -> { instance_options[:account_relationships] }

  # has_one :preview_card, key: :card, serializer: REST::PreviewCardSerializer, if: :preview_card?
  has_one :preloadable_poll, key: :poll, serializer: REST::PollSerializer, unless: ->(object) { object.object.poll_id.nil? }
  has_one :life_event, serializer: REST::LifeEventSerializer, unless: :post_life_event_with_location?
  has_one :status_question, serializer: REST::StatusQuestionSerializer, unless: ->(object) { object.object.status_question_id.nil? }
  has_one :status_target, serializer: REST::StatusTargetSerializer, unless: ->(object) { object.object.status_target_id.nil? }

  def id
    object.id.to_s
  end

  def backdated_timestamp
    object.backdated_timestamp.to_s
  end

  def share_status_account_id
    object.share_status_account_id.to_s
  end

  def without_replies?
    !instance_options[:without_replies].nil? || instance_options[:without_replies]
  end

  def should_serialize_target_account?
    object.target_account_id.to_s != object.account_id.to_s
  end

  def without_favourites?
    !instance_options[:without_favourites].nil? && instance_options[:without_favourites]
  end

  def show_reblogs?
    return false if object.reblog_of_id.nil?
    return true if object.reblog&.visibility == 'public'

    if object.reblog&.visibility == 'private'
      return current_user.account_id == object.reblog.account.id
    end

    if object.reblog&.visibility == 'friend'
      return true if current_user.account_id == object.reblog.account.id
      return instance_options[:account_relationships]&.friend&.[](object.reblog.account.id) if with_friendship_status?
    end

    false
  end

  def not_show_reblogs
    !show_reblogs? && !object.reblog_of_id.nil?
  end

  def replies
    replies = instance_options[:comments][object.id] if instance_options[:comments].present?
    if replies.blank?
      replies ||= object.highly_rated_replies
    else
      replies[0].suggested_by = :friend
    end
    replies
  end

  def favourites
    favourites = instance_options[:favourites][object.id]&.each_slice(3).to_a if instance_options[:favourites].present?
    if favourites.present?
      favourites = favourites.flatten
      favourites[0].suggested_by = :friend if favourites[0].is_a?(Favourite)
    end
    favourites || []
  end

  def with_friendship_status?
    !instance_options[:account_relationships].nil?
  end

  def account_relationships
    if current_user[:account_id] == object[:account_id]
      nil
    else
      {
        following: instance_options[:account_relationships].following[object.account_id] ? true : false,
        blocking: !instance_options[:account_relationships].blocking[object.account_id].nil? || !instance_options[:account_relationships].blocking[object.share_status_account_id].nil?,
        blocked_by: !instance_options[:account_relationships].blocked_by[object.account_id].nil? || !instance_options[:account_relationships].blocked_by[object.share_status_account_id].nil?,
      }
    end
  end

  def group_account_relationship
    {
      member: !instance_options[:group_account_relationships].member_map[object.account_id].nil?,
      admin: !instance_options[:group_account_relationships].admin_map[object.account_id].nil?,
      moderator: !instance_options[:group_account_relationships].moderator_map[object.account_id].nil?,
    }
  end

  def instance_options?
    !instance_options[:group_account_relationships].nil? && instance_options[:group_account_relationships].instance_of?(GroupAccountRelationshipsPresenter)
  end

  def score
    object.score ? object.score.to_s : object.id.to_s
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
    defined?(current_user) && !current_user.nil?
  end

  def show_application?
    object.account.user_shows_application? || (!current_user.nil? && current_user.account_id == object.account_id)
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

  def favourited
    if instance_options && instance_options[:status_relationships]
      instance_options[:status_relationships].favourites_map[object.id] || false
    else
      current_user.account.favourited?(object)
    end
  end

  def viewer_reaction
    # TODO: Use presenter to avoiding duplicate database queries
    if instance_options[:page_id].present?
      return current_user.account.viewer_reaction?(object, instance_options[:page_id])
    end

    if instance_options && instance_options[:status_relationships]
      instance_options[:status_relationships].reactions_map[object.id] || nil
    else
      current_user.account.viewer_reaction?(object)
    end
  end

  def reblogged
    if instance_options && instance_options[:status_relationships]
      instance_options[:status_relationships].reblogs_map[object.id] || false
    else
      current_user.account.reblogged?(object)
    end
  end

  # def muted
  #   if instance_options && instance_options[:status_relationships]
  #     instance_options[:status_relationships].mutes_map[object.conversation_id] || false
  #   else
  #     current_user.account.muting_conversation?(object.conversation)
  #   end
  # end

  def bookmarked
    if instance_options && instance_options[:status_relationships]
      instance_options[:status_relationships].bookmarks_map[object.id] || false
    else
      current_user.account.bookmarked?(object)
    end
  end

  def pinned
    return instance_options[:pinned] if (object.group_id.nil? || object.page_id.nil? || object.event_id.nil?) && instance_options[:pinned].present?
    if instance_options && instance_options[:status_relationships]
      instance_options[:status_relationships].pins_map[object.id] || false
    else
      current_user.account.pinned?(object)
    end
  end

  def notify
    if instance_options && instance_options[:status_relationships]
      instance_options[:status_relationships].notifications_map[object.id] || false
    else
      false
    end
  end

  def pinnable?
    return true if object.group_id.nil? || object.page_id.nil? || object.event_id.nil?
    current_user? &&
      current_user.account_id == object.account_id &&
      !object.reblog? &&
      %w(public friend).include?(object.visibility)
  end

  def source_requested?
    instance_options[:source_requested]
  end

  def page?
    !object.page_id.nil? && instance_options[:page_relationships].present?
  end

  def page_admin_or_moderator?
    check_admin = false
    if instance_options[:page_relationships].present?
      check_admin = !instance_options[:page_relationships].admin_page[object.page_id] || !instance_options[:page_relationships].moderator_page[object.page_id]
    elsif current_user? && object.page.present?
      object.page.page_accounts.each do |page_account|
        if current_user.account_id == page_account.account_id && %w(admin moderator).include?(page_account.role)
          check_admin = true
        end
      end
    end
    check_admin
  end

  def post_life_event_with_location?
    in_page_or_group? && object.place_id.nil?
  end

  def in_page_or_group?
    object.page || object.group
  end

  def in_user_page_or_page?
    object.group.nil? && object.event.nil?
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

  # def preview_card?
  #   card.present?
  # end

  def uuid
    instance_options[:uuid] || id.to_s
  end

  def off_comment
    object.off_comment?(current_user&.account, instance_options[:page_owner_id], instance_options[:page_relationships], instance_options[:account_relationships]) if defined?(current_user) && current_user&.account
  end

  def mentions
    block_ids = current_user&.account&.excluded_from_timeline_account_ids || []
    object.ordered_mentions.reject { |mention| block_ids.include? mention.account_id.to_i }
  end

  class ApplicationSerializer < ActiveModel::Serializer
    attributes :name, :website
  end

  class MentionSerializer < ActiveModel::Serializer
    attributes :id, :display_name, :mentions_status
    attribute :account_relationships, if: :instance_options?

    def instance_options?
      !instance_options[:account_relationships].nil? && instance_options[:account_relationships].instance_of?(AccountRelationshipsPresenter)
    end

    def id
      object.account_id.to_s
    end

    def display_name
      object.account.display_name
    end

    def account_relationships
      {
        blocking: !instance_options[:account_relationships].blocking[object.account.id].nil?,
        blocked_by: !instance_options[:account_relationships].blocked_by[object.account.id].nil?,
      }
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
