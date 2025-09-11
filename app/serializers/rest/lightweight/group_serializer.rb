# frozen_string_literal: true

class REST::Lightweight::GroupSerializer < ActiveModel::Serializer
  include RoutingHelper
  attributes :id, :title, :post_permission_setting, :post_approval_setting, :member_count, :is_private, :is_visible, :inactivate_reason,
             :group_status_alerts_count, :group_reported_statuses_count, :group_pending_statuses_count, :average_status
  attribute :group_relationship, if: :instance_options?

  has_one :banner, serializer: REST::Lightweight::MediaAttachmentWithoutStatusSerializer

  def id
    object.id.to_s
  end

  def score
    object.score ? object.score.to_s : object.id.to_s
  end

  delegate :description, to: :object

  def description_html
    Formatter.instance.formatGroupDescription(object.description).strip
  end

  def url
    "/api/v1/groups/#{object.id}"
  end

  def average_status
    Integer(object.statuses_count / ((Time.now.utc.to_time - object.created_at.to_time) / 1.month.second)) if object.statuses_count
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
end
