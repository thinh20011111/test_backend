# frozen_string_literal: true

class REST::Course::ListCourseSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :title, :status, :followers_count, :participants_count, :rating, :rating_count, :video_counts, :note, :price, :free, :allow_discussion, :age_restrictions,
             :phone_number, :visibility, :address, :location, :created_at, :updated_at

  attribute :course_relationships, if: :instance_options?
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :banner, serializer: REST::Lightweight::MediaAttachmentSerializer
  belongs_to :page_owner, serializer: REST::Lightweight::PageSerializer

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

  def course_relationships
    {
      follow_course: !instance_options[:course_relationships].follow_course[object.id].nil?,
      host_course: !instance_options[:course_relationships].host_course[object.id].nil?,
      invitation_host_course: !instance_options[:course_relationships].invitation_host_course[object.id].nil?,
      participant_course: !instance_options[:course_relationships].participant_course[object.id].nil?,
    }
  end

  def instance_options?
    !instance_options[:course_relationships].nil? && instance_options[:course_relationships].instance_of?(CourseRelationshipsPresenter)
  end
end
