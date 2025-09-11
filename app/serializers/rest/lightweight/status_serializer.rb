# frozen_string_literal: true

class REST::Lightweight::StatusSerializer < ActiveModel::Serializer
  attributes :id, :created_at, :backdated_time, :content, :visibility, :post_type, :in_reply_to_id, :favourites_count, :view_3s, :course_id, :share_product_or_course, :count_report
  attribute :in_reply_to_parent_id
  attribute :account_relationships, if: :with_account_relationship?

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :page, serializer: REST::Lightweight::LitePageSerializer
  belongs_to :page_owner, serializer: REST::Lightweight::LitePageSerializer
  belongs_to :group, serializer: REST::Lightweight::GroupSerializer
  belongs_to :reblog, serializer: REST::Lightweight::StatusSerializer
  has_many :media_attachments, serializer: REST::Lightweight::MediaAttachmentSerializer
  has_one :life_event, key: :life_event, serializer: REST::LifeEventSerializer, unless: :in_page_or_group?
  belongs_to :event, serializer: REST::Lightweight::EventSerializer

  belongs_to :shared_event, serializer: REST::Lightweight::EventSerializer
  belongs_to :shared_project, serializer: REST::Lightweight::ProjectSerializer
  belongs_to :shared_recruit, serializer: REST::Lightweight::RecruitSerializer
  belongs_to :shared_music, serializer: REST::Lightweight::LiteMusicSerializer
  belongs_to :shared_page, serializer: REST::Lightweight::PageSerializer, unless: ->(object) { object.object.shared_page_id.nil? }
  belongs_to :shared_group, serializer: REST::Lightweight::GroupSerializer, unless: ->(object) { object.object.shared_group_id.nil? }

  def id
    object.id.to_s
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

  def with_account_relationship?
    !instance_options[:account_relationships].nil?
  end

  def account_relationships
    {
      following: instance_options[:account_relationships].following[object.account_id] ? true : false,
      blocking: !instance_options[:account_relationships].blocking[object.account_id].nil? || !instance_options[:account_relationships].blocking[object.share_status_account_id].nil?,
      blocked_by: !instance_options[:account_relationships].blocked_by[object.account_id].nil? || !instance_options[:account_relationships].blocked_by[object.share_status_account_id].nil?,
    }
  end

  def attributes(*args)
    super.reject { |k, v| v.blank? }
  end
end
