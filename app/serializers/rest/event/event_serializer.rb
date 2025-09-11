# frozen_string_literal: true

class REST::Event::EventSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :title, :description, :description_html, :visibility, :status,
             :users_interested_count, :users_going_count, :users_maybe_count, :shared_event_to_group_count,
             :start_time, :end_time, :requirement, :address, :location, :statuses_count

  attribute :event_relationship, if: :instance_options?

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  # belongs_to :event_category, serializer: REST::Page::PageCategoriesSerializer
  belongs_to :category, serializer: REST::Page::PageCategoriesSerializer
  has_one :banner, serializer: REST::Lightweight::MediaAttachmentSerializer
  has_one :page, serializer: REST::Lightweight::PageSerializer # data for notification
  # has_one :group, serializer: REST::GroupSerializer
  belongs_to :page_owner, serializer: REST::Lightweight::PageSerializer
  belongs_to :report_violation, serializer: REST::Lightweight::ReportViolationSerializer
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

  def event_relationship
    status = ''
    if !instance_options[:event_relationships].going_event[object.id].nil?
      status = 'going'
    elsif !instance_options[:event_relationships].interested_event[object.id].nil?
      status = 'interested'
    elsif !instance_options[:event_relationships].maybe_event[object.id].nil?
      status = 'maybe'
    end
    {
      host_event: !instance_options[:event_relationships].host_event[object.id].nil?,
      invitation_host_event: !instance_options[:event_relationships].invitation_host_event[object.id].nil?,
      invitation_event: !instance_options[:event_relationships].invitation_event[object.id].nil?,
      status: status,
    }
  end

  def instance_options?
    !instance_options[:event_relationships].nil? && instance_options[:event_relationships].instance_of?(EventRelationshipsPresenter)
  end

  delegate :description, to: :object

  def description_html
    Formatter.instance.formatGroupDescription(object.description).strip
  end
end
