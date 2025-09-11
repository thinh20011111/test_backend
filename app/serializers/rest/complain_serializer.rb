# frozen_string_literal: true

class REST::ComplainSerializer < ActiveModel::Serializer
  attributes :id, :status, :note, :note_admin, :entity_type, :entity_id, :account_id
  attribute :report_violation
  attribute :account_approve
  has_many :media_attachments, serializer: REST::MediaAttachmentSerializer
  belongs_to :page, if: :page_type?
  belongs_to :target_account, if: :account_type?, serializer: REST::Lightweight::AccountSerializer
  belongs_to :event, if: :event_type?
  belongs_to :group, if: :group_type?
  belongs_to :recruit, if: :recruit_type?
  belongs_to :project, if: :project_type?
  belongs_to :music, if: :music_type?
  
  def report_violation
    report_violation = object.report_violation
    return nil if report_violation.nil?
    {
      id: report_violation.id,
      report_violation_status: report_violation.report_violation_status,
      report_category: report_violation.report_category
    }
  end

  def account_approve
    return nil if object.account_approve.nil?
    {
      id: object.account_approve.id.to_s,
      display_name: object.account_approve.display_name
    }
  end

  def id
    object.id.to_s
  end

  def entity_id
    object.entity_id.to_s
  end

  def account_id
    object.account_id.to_s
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

  def recruit_type?
    object.entity_type == 'Recruit'
  end

  def project_type?
    object.entity_type == 'Project'
  end

  def music_type?
    object.entity_type == 'Music'
  end

  class PageSerializer < ActiveModel::Serializer
    attributes :id, :title

    def id
      object.id.to_s
    end
  end

  class RecruitSerializer < ActiveModel::Serializer
    attributes :id, :title

    def id
      object.id.to_s
    end
  end

  class GroupSerializer < ActiveModel::Serializer
    attributes :id, :title

    def id
      object.id.to_s
    end
  end

  class EventSerializer < ActiveModel::Serializer
    attributes :id, :title

    def id
      object.id.to_s
    end
  end

  class ProjectSerializer < ActiveModel::Serializer
    attributes :id, :title

    def id
      object.id.to_s
    end
  end

  class MusicSerializer < ActiveModel::Serializer
    attributes :id, :name

    def id
      object.id.to_s
    end
  end
end
