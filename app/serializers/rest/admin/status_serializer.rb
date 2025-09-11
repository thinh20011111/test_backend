# frozen_string_literal: true

class REST::Admin::StatusSerializer < ActiveModel::Serializer
  attributes :id, :created_at, :backdated_time, :in_reply_to_id, :in_reply_to_account_id,
             :sensitive, :spoiler_text, :visibility, :language, :post_type,
             :reblogs_count,
             :score, :hidden, :processing, :related_category

  attribute :reblogged, if: :current_user?
  attribute :muted, if: :current_user?

  attribute :content, unless: :source_requested?
  attribute :text, if: :source_requested?
  attribute :card
  attribute :uuid

  belongs_to :reblog, serializer: REST::StatusSerializer
  belongs_to :post_category
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :status_background, serializer: REST::StatusBackgroundSerializer
  belongs_to :status_activity, serializer: REST::StatusActivitySerializer
  belongs_to :tagable_page, serializer: REST::Lightweight::PageSerializer
  belongs_to :place, serializer: REST::Lightweight::PageSerializer
  belongs_to :group, serializer: REST::Lightweight::GroupSerializer, if: :in_page_or_group?
  belongs_to :page, serializer: REST::Lightweight::PageSerializer, if: :in_page_or_group?
  belongs_to :page_owner, serializer: REST::Lightweight::PageSerializer
  belongs_to :album, serializer: REST::AlbumSerializer
  belongs_to :event, serializer: REST::Event::EventSerializer
  belongs_to :project, serializer: REST::Project::ProjectSerializer
  belongs_to :course, serializer: REST::Course::CourseSerializer
  belongs_to :series, serializer: REST::SeriesSerializer
  belongs_to :shared_event, serializer: REST::Event::EventSerializer
  belongs_to :shared_project, serializer: REST::Project::ProjectSerializer
  belongs_to :shared_recruit, serializer: REST::Recruit::RecruitSerializer
  belongs_to :shared_course, serializer: REST::Course::CourseSerializer
  belongs_to :shared_product, serializer: REST::Product::ProductSearchSerializer
  belongs_to :shared_page, serializer: REST::Lightweight::PageSerializer
  belongs_to :shared_group, serializer: REST::Lightweight::GroupSerializer
  belongs_to :target_account, serializer: REST::Lightweight::AccountSerializer

  has_many :media_attachments, serializer: REST::Lightweight::MediaAttachmentSerializer
  has_many :ordered_mentions, key: :mentions
  has_many :tags
  has_many :emojis, serializer: REST::CustomEmojiSerializer
  has_many :status_tags, serializer: REST::StatusTagSerializer

  has_one :preview_card, key: :card, serializer: REST::PreviewCardSerializer, if: :preview_card?
  has_one :preloadable_poll, key: :poll, serializer: REST::PollSerializer
  has_one :life_event, key: :life_event, serializer: REST::LifeEventSerializer, unless: :in_page_or_group?
  has_one :status_question, serializer: REST::StatusQuestionSerializer
  has_one :status_target, serializer: REST::StatusTargetSerializer

  def id
    object.id.to_s
  end
  
  def score
    object.score ? object.score.to_s : object.id.to_s
  end

  def in_reply_to_id
    object.in_reply_to_id&.to_s
  end

  def current_user?
    defined?(current_user) && !current_user.nil?
  end

  def show_application?
    object.account.user_shows_application? || (!current_user.nil? && current_user.account_id == object.account_id)
  end

  def visibility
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

  def uuid
    instance_options[:uuid] || id.to_s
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
