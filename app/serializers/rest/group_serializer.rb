# frozen_string_literal: true

class REST::GroupSerializer < ActiveModel::Serializer
  include RoutingHelper

  attribute :group_relationship, if: :instance_options?
  attributes :id, :title, :username, :description, :description_html,
             :cover_image_url, :is_archived, :member_count, :request_member_count, :earn_money,
             :created_at, :slug, :url, :count_report, :status,
             :tags, :category, :requires_post_approval,
             :is_private, :is_visible, :inactivate_reason, :monitored_keywords, :updated_at,
             :average_status, :last_status_at, :post_permission_setting, :post_approval_setting, :score

  has_one :banner, serializer: REST::Lightweight::MediaAttachmentWithoutStatusSerializer
  belongs_to :place, serializer: REST::Page::PageSerializer
  belongs_to :report_violation, serializer: REST::Lightweight::ReportViolationSerializer
  belongs_to :complain, serializer: REST::Lightweight::ComplainSerializer

  def id
    object.id.to_s
  end

  def score
    object.score ? object.score.to_s : object.id.to_s
  end

  def group_relationship
    {
      member: !instance_options[:group_relationships].member_map[object.id].nil?,
      admin: !instance_options[:group_relationships].admin_map[object.id].nil?,
      moderator: !instance_options[:group_relationships].moderator_map[object.id].nil?,
      requested: !instance_options[:group_relationships].requested_map[object.id].nil?,
      invited: !instance_options[:group_relationships].invited_map[object.id].nil?,
      follow: !instance_options[:group_relationships].follow_map[object.id].nil?,
      admin_invitation: !instance_options[:group_relationships].admin_invitation_map[object.id].nil?,
      moderator_invitation: !instance_options[:group_relationships].moderator_invitation_map[object.id].nil?,
      owner: !instance_options[:group_relationships].owner_map[object.id].nil?,
    }
  end

  def instance_options?
    !instance_options[:group_relationships].nil? && instance_options[:group_relationships].instance_of?(GroupRelationshipsPresenter)
  end

  delegate :description, to: :object

  def description_html
    Formatter.instance.formatGroupDescription(object.description).strip
  end

  def cover_image_url
    if object.cover_image_file_name and object.cover_image_file_name.start_with? '://groups/'
      return clean_migrated_url
    end

    full_asset_url(object.cover_image.url)
  end

  def url
    "/api/v1/groups/#{object.id}"
  end

  def average_status
    Integer(object.statuses_count / ((Time.now.utc.to_time - object.created_at.to_time) / 1.month.second)) if object.statuses_count
  end
end
