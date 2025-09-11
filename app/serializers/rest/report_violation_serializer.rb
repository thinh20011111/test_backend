# frozen_string_literal: true

class REST::ReportViolationSerializer < ActiveModel::Serializer
  attributes :id, :report_violation_status, :note

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :report_category, serializer: REST::ReportCategorySerializer
  belongs_to :account_approve, serializer: REST::Lightweight::AccountApproveSerializer
  belongs_to :page, if: :page_type?, serializer: REST::Lightweight::PageSerializer
  belongs_to :target_account, if: :account_type?, serializer: REST::Lightweight::AccountSerializer
  belongs_to :event, if: :event_type?, serializer: REST::Event::EventSerializer
  belongs_to :group, if: :group_type?, serializer: REST::GroupSerializer
  belongs_to :course, if: :course_type?, serializer: REST::Course::CourseSerializer
  belongs_to :recruit, if: :recruit_type?, serializer: REST::Recruit::RecruitSerializer
  belongs_to :project, if: :project_type?, serializer: REST::Project::ProjectSerializer
  belongs_to :product, if: :product_type?, serializer: REST::Product::ProductSerializer
  belongs_to :music, if: :music_type?, serializer: REST::Music::MusicSerializer
  belongs_to :comment, if: :comment_type?, serializer: REST::CommentSerializer
  belongs_to :tag, if: :tag_type?, serializer: REST::TagSerializer
  has_many :media_attachments, serializer: REST::Lightweight::MediaAttachmentSerializer
  def id
    object.id.to_s
  end

  def page_type?
    object.entity_type == 'Page'
  end

  def account_type?
    object.entity_type == 'Account'
  end

  def event_type?
    object.entity_type == 'Event'
  end

  def group_type?
    object.entity_type == 'Group'
  end

  def course_type?
    object.entity_type == 'Course'
  end

  def recruit_type?
    object.entity_type == 'Recruit'
  end

  def project_type?
    object.entity_type == 'Project'
  end

  def product_type?
    object.entity_type == 'Product'
  end

  def music_type?
    object.entity_type == 'Music'
  end

  def tag_type?
    object.entity_type == 'Tag'
  end

  def comment_type?
    object.entity_type == 'Comment'
  end
end
