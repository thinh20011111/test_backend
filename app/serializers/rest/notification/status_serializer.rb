# frozen_string_literal: true

class REST::Notification::StatusSerializer < ActiveModel::Serializer
  attributes :id, :content, :visibility, :post_type, :in_reply_to_id, :favourites_count, :view_3s, :target_account_id, :commenters_count, :reblogs_count, :course_id, :reblog_of_id, :reactions
  attribute :in_reply_to_parent_id

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :page, serializer: REST::Lightweight::LitePageSerializer
  belongs_to :page_owner, serializer: REST::Lightweight::LitePageSerializer
  belongs_to :group, serializer: REST::Lightweight::GroupSerializer
  belongs_to :reblog, serializer: REST::Notification::ReblogSerializer
  belongs_to :thread, serializer: REST::Notification::ThreadSerializer
  # has_many :media_attachments, serializer: REST::Lightweight::MediaAttachmentWithoutStatusSerializer
  has_one :life_event, serializer: REST::LifeEventSerializer, unless: :in_page_or_group?
  belongs_to :event, serializer: REST::Lightweight::EventSerializer
  belongs_to :project, serializer: REST::Lightweight::LiteProjectSerializer
  # belongs_to :course, serializer: REST::Lightweight::CourseSerializer
  belongs_to :shared_project, serializer: REST::Lightweight::ProjectSerializer
  belongs_to :shared_recruit, serializer: REST::Lightweight::RecruitSerializer
  belongs_to :shared_event, serializer: REST::Lightweight::EventSerializer
  belongs_to :shared_course, serializer: REST::Lightweight::CourseSerializer
  belongs_to :shared_music, serializer: REST::Lightweight::LiteMusicSerializer
  has_many :status_tag_with_includes, key: :status_tags, serializer: REST::StatusTagSerializer
  has_many :mentions, serializer: REST::MentionSerializer

  def id
    object.id.to_s
  end

  def event
    if object.event.present?
      object.event
    elsif object.thread.present? && object.thread.event.present?
      object.thread.event
    end
  end

  def reblog_of_id
    object.reblog_of_id.to_s
  end

  def target_account_id
    object.target_account_id.to_s
  end

  def in_reply_to_id
    object.in_reply_to_id&.to_s
  end

  def in_reply_to_parent_id
    object&.thread&.in_reply_to_id&.to_s
  end

  def in_page_or_group?
    object.page || object.group
  end
end
