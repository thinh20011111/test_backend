# frozen_string_literal: true

class REST::CreatedStatusSerializer < ActiveModel::Serializer
  attributes :id, :created_at, :backdated_time, :in_reply_to_id, :in_reply_to_account_id, :share_product_or_course,
             :sensitive, :spoiler_text, :visibility, :language, :post_type, :share_status_account_id, :share_status_page_id,
             :replies_count, :off_comment, :reblogs_count, :post_category_id,
             :favourites_count, :reactions, :replies_total, :score, :hidden, :notify, :processing, :view_3s, :source_deleted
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

  belongs_to :reblog, serializer: REST::StatusSerializer, unless: ->(object) { object.object.reblog_of_id.nil? }
  # belongs_to :application, if: :show_application?
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :status_background, serializer: REST::StatusBackgroundSerializer, unless: ->(object) { object.object.status_background_id.nil? }
  belongs_to :status_activity, serializer: REST::StatusActivitySerializer, unless: ->(object) { object.object.status_activity_id.nil? }
  belongs_to :tagable_page, serializer: REST::Lightweight::PageSerializer, unless: ->(object) { object.object.tagable_page_id.nil? }
  belongs_to :place, serializer: REST::Lightweight::PageSerializer, unless: ->(object) { object.object.place_id.nil? }
  belongs_to :group, serializer: REST::Lightweight::GroupSerializer, if: :in_page_or_group?
  belongs_to :page, serializer: REST::Lightweight::PageSerializer, if: :in_page_or_group?
  belongs_to :page_owner, serializer: REST::Lightweight::PageSerializer, unless: ->(object) { object.object.page_owner_id.nil? }
  belongs_to :album, serializer: REST::AlbumSerializer, unless: ->(object) { object.object.album_id.nil? }
  belongs_to :event, serializer: REST::Event::EventSerializer, unless: ->(object) { object.object.event_id.nil? }
  belongs_to :project, serializer: REST::Project::ProjectSerializer, unless: ->(object) { object.object.project_id.nil? }
  # belongs_to :course, serializer: REST::Course::CourseSerializer
  # belongs_to :series, serializer: REST::SeriesSerializer
  belongs_to :shared_event, serializer: REST::Event::EventSerializer, unless: ->(object) { object.object.shared_event_id.nil? }
  belongs_to :shared_project, serializer: REST::Project::ProjectSerializer, unless: ->(object) { object.object.shared_project_id.nil? }
  belongs_to :shared_recruit, serializer: REST::Recruit::RecruitSerializer, unless: ->(object) { object.object.shared_recruit_id.nil? }
  # belongs_to :shared_course, serializer: REST::Course::CourseSerializer, unless: ->(object) { object.object.status_question_id.nil? }
  # belongs_to :shared_product, serializer: REST::Product::ProductSearchSerializer, unless: ->(object) { object.object.status_question_id.nil? }
  belongs_to :shared_page, serializer: REST::Lightweight::PageSerializer, unless: ->(object) { object.object.shared_page_id.nil? }
  belongs_to :shared_group, serializer: REST::Lightweight::GroupSerializer, unless: ->(object) { object.object.shared_group_id.nil? }
  belongs_to :shared_music, serializer: REST::Lightweight::MusicSerializer, unless: ->(object) { object.object.shared_music_id.nil? }
  belongs_to :target_account, serializer: REST::Lightweight::AccountSerializer, if: :should_serialize_target_account?

  has_many :media_attachments, serializer: REST::Lightweight::MediaAttachmentSerializer, if: ->(object) { object.instance_options[:status_params][:media_ids].present? }

  has_many :ordered_mentions, key: :mentions, if: ->(object) { object.instance_options[:status_params][:mention_ids].present? }, include: :account
  has_many :tags
  # has_many :emojis, serializer: REST::CustomEmojiSerializer
  has_many :status_tag_with_includes, key: :status_tags, serializer: REST::StatusTagSerializer, account_relationships: -> { instance_options[:account_relationships] }, if: ->(object) { object.instance_options[:status_params][:tags].present? }

  # has_one :preview_card, key: :card, serializer: REST::PreviewCardSerializer, if: :preview_card?
  has_one :preloadable_poll, key: :poll, serializer: REST::PollSerializer, unless: ->(object) { object.object.poll_id.nil? }
  has_one :life_event, key: :life_event, serializer: REST::LifeEventSerializer, unless: :in_page_or_group?
  has_one :status_question, serializer: REST::StatusQuestionSerializer, unless: ->(object) { object.object.status_question_id.nil? }
  has_one :status_target, serializer: REST::StatusTargetSerializer, unless: ->(object) { object.object.status_target_id.nil? }

  def id
    object.id.to_s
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
    false
  end

  def viewer_reaction
    nil
  end

  def reblogged
    false
  end

  def muted
    false
  end

  def bookmarked
    false
  end

  def pinned
    false
  end

  def notify
    false
  end

  def should_serialize_target_account?
    object.target_account_id.to_s != object.account_id.to_s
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
    if current_user? && object.page.present?
      object.page.page_accounts.each do |page_account|
        if current_user.account_id == page_account.account_id && (page_account.role == 'admin' || page_account.role == 'moderator')
          check_admin = true
        end
      end
    end
    check_admin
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
    object.off_comment?(current_user&.account, instance_options[:page_owner_id]) if defined?(current_user) && current_user&.account
  end

  def check_field_nil?(field)
    object.respond_to?(field) && object.send(field).present?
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
