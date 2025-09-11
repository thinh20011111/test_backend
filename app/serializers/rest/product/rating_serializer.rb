# frozen_string_literal: true

class REST::Product::RatingSerializer < ActiveModel::Serializer
  attributes :id, :created_at, :backdated_time, :in_reply_to_id, :in_reply_to_account_id,
             :sensitive, :spoiler_text, :visibility, :language, :post_type, :content,
             :replies_count, :off_comment, :reblogs_count, :post_category_id,
             :favourites_count, :reactions, :replies_total, :score, :hidden, :notify, :processing

  has_many :media_attachments, serializer: REST::Lightweight::MediaAttachmentSerializer
  has_many :replies, serializer: REST::CommentSerializer
  has_many :favourites, serializer: REST::FavouriteSerializer, unless: :without_favourites?
  def id
    object.id.to_s
  end
  
  def without_favourites?
    !instance_options[:without_favourites].nil? && instance_options[:without_favourites]
  end

  def replies
    Status.unscoped.find_by(in_reply_to_id: object.id)
  end

  def favourites
    favourites = object.favourites.where(id: instance_options[:favourites].pluck(:id)).limited_favourites if instance_options[:favourites].present?
    if favourites.blank?
      favourites ||= object.favourites.reorder(id: :desc).limited_favourites
    else
      favourites[0].suggested_by = :friend
    end
    favourites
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
    !current_user.nil?
  end

  def show_application?
    object.account.user_shows_application? || (current_user? && current_user.account_id == object.account_id)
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

  def reblogged
    if instance_options && instance_options[:relationships]
      instance_options[:relationships].reblogs_map[object.id] || false
    else
      current_user.account.reblogged?(object)
    end
  end

  def muted
    if instance_options && instance_options[:relationships]
      instance_options[:relationships].mutes_map[object.conversation_id] || false
    else
      current_user.account.muting_conversation?(object.conversation)
    end
  end

  def bookmarked
    if instance_options && instance_options[:relationships]
      instance_options[:relationships].bookmarks_map[object.id] || false
    else
      current_user.account.bookmarked?(object)
    end
  end

  def pinned
    return instance_options[:pinned] if object.group_id.nil? || object.page_id.nil? || object.event_id.nil?
    if instance_options && instance_options[:relationships]
      instance_options[:relationships].pins_map[object.id] || false
    else
      current_user.account.pinned?(object)
    end
  end

  def notify
    if instance_options && instance_options[:relationships]
      instance_options[:relationships].notifications_map[object.id.to_s] || false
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

  def ordered_mentions
    object.active_mentions.to_a.sort_by(&:id)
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

  def preview_card?
    !object.preview_card.nil?
  end

  def off_comment
    object.off_comment?(current_user&.account) if current_user&.account
  end

  class ApplicationSerializer < ActiveModel::Serializer
    attributes :name, :website
  end

  class MentionSerializer < ActiveModel::Serializer
    attributes :id, :display_name, :mentions_status

    def id
      object.account_id.to_s
    end

    def display_name
      object.account_display_name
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
