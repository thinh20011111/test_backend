# frozen_string_literal: true

class REST::GroupMomentSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :title, :username, :description, :description_html,
             :cover_image_url, :is_archived, :member_count, :request_member_count, :earn_money,
             :created_at, :slug, :url,
             :tags, :requires_post_approval,
             :is_private, :is_visible, :inactivate_reason, :monitored_keywords, :updated_at,
             :average_status, :last_status_at, :post_permission_setting, :post_approval_setting, :score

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
