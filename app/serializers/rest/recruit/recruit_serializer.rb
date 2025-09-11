# frozen_string_literal: true

class REST::Recruit::RecruitSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :title, :job_description, :company_description, :requirement, :benefits, :work_experience,
             :working_form, :level, :recruitments_count, :gender, :salary_min, :salary_max, :status,
             :due_date, :followers_count, :candidates_count, :visibility, :address, :location, :created_at, :updated_at,
             :recruit_applys_count

  attribute :recruit_relationships, if: :instance_options?
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer, if: -> { object.page_owner_id.blank? }
  belongs_to :recruit_category, serializer: REST::Recruit::RecruitCategoriesSerializer
  belongs_to :banner, serializer: REST::Lightweight::MediaAttachmentSerializer
  belongs_to :report_violation, serializer: REST::Lightweight::ReportViolationSerializer
  belongs_to :page, serializer: REST::Lightweight::PageSerializer
  belongs_to :page_owner, serializer: REST::Lightweight::PageSerializer
  belongs_to :province, serializer: REST::ProvinceSerializer
  belongs_to :district, serializer: REST::DistrictSerializer
  belongs_to :ward, serializer: REST::WardSerializer
  belongs_to :complain, serializer: REST::Lightweight::ComplainSerializer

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

  def recruit_relationships
    status = ''
    if !instance_options[:recruit_relationships].apply_pending[object.id].nil?
      status = 'pending'
    elsif !instance_options[:recruit_relationships].apply_approved[object.id].nil?
      status = 'approved'
    elsif !instance_options[:recruit_relationships].apply_rejected[object.id].nil?
      status = 'rejected'
    end
    {
      host_recruit: !instance_options[:recruit_relationships].host_recruit[object.id].nil?,
      follow_recruit: !instance_options[:recruit_relationships].follow_recruit[object.id].nil?,
      apply_recruit: status,
      invitation_follow_recruit: !instance_options[:recruit_relationships].invitation_follow_recruit[object.id].nil?,
    }
  end

  def instance_options?
    !instance_options[:recruit_relationships].nil? && instance_options[:recruit_relationships].instance_of?(RecruitRelationshipsPresenter)
  end
end
