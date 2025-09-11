# frozen_string_literal: true

class REST::Project::ProjectSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :title, :description_project, :description_company, :phone_number, :status, :visibility,
             :plan, :target_value, :real_value, :donate_value, :start_date, :due_date, :note, :approval_time,
             :followers_count, :backers_count, :address, :risks, :refund_policy, :location, :created_at, :updated_at,
             :statuses_count, :shares_count, :project_donates_count

  attribute :project_relationship, if: :instance_options?

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer, if: -> { object.page_owner_id.blank? }
  belongs_to :category, serializer: REST::Recruit::RecruitCategoriesSerializer
  has_one :banner, serializer: REST::Lightweight::MediaAttachmentSerializer
  has_one :introduction_video, serializer: REST::Lightweight::MediaAttachmentSerializer
  has_one :business_license, serializer: REST::Lightweight::MediaAttachmentSerializer
  has_one :commitment_form, serializer: REST::Lightweight::MediaAttachmentSerializer
  has_one :pitchdeck, serializer: REST::Lightweight::MediaAttachmentSerializer

  has_one :page, serializer: REST::Lightweight::PageSerializer
  belongs_to :page_owner, serializer: REST::Lightweight::PageSerializer
  belongs_to :moderator, serializer: REST::Lightweight::AccountSerializer
  belongs_to :report_violation, serializer: REST::Lightweight::ReportViolationSerializer
  belongs_to :complain, serializer: REST::Lightweight::ComplainSerializer

  def project_relationship
    {
      invitation_follow_project: !instance_options[:project_relationships].invitation_follow_project[object.id].nil?,
      follow_project: !instance_options[:project_relationships].follow_project[object.id].nil?,
      host_project: !instance_options[:project_relationships].host_project[object.id].nil?,
      invitation_host_project: !instance_options[:project_relationships].invitation_host_project[object.id].nil?,
      backer_project: !instance_options[:project_relationships].backer_project[object.id].nil?,
    }
  end

  def instance_options?
    !instance_options[:project_relationships].nil? && instance_options[:project_relationships].instance_of?(ProjectRelationshipsPresenter)
  end

  def id
    object.id.to_s
  end

  # def location
  #   parse_wkt(object.location) if object.location
  # end

  # def parse_wkt(location)
  #   point = RGeo::Geographic.spherical_factory(srid: 4326).parse_wkt(location.to_s)
  #   {
  #     'lat': point.latitude,
  #     'lng': point.longitude,
  #   }
  # end
end
