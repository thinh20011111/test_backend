# frozen_string_literal: true

class REST::ListProjectSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :title, :description_project, :description_company, :phone_number, :status, :visibility,
             :target_value, :real_value, :donate_value, :start_date, :due_date, :approval_time,
             :followers_count, :backers_count, :location, :created_at, :updated_at

  attribute :project_relationship, if: :instance_options?
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :page_owner, serializer: REST::Lightweight::PageSerializer
  has_one :banner, serializer: REST::Lightweight::MediaAttachmentWithoutStatusSerializer

  def project_relationship
    {
      follow_project: !instance_options[:project_relationships].follow_project[object.id].nil?,
      host_project: !instance_options[:project_relationships].host_project[object.id].nil?,
      invitation_host_project: !instance_options[:project_relationships].invitation_host_project[object.id].nil?,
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
