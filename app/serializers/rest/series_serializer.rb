# frozen_string_literal: true

class REST::SeriesSerializer < ActiveModel::Serializer
  include RoutingHelper
  attributes :id, :title, :description, :created_at, :visibility, :media_count, :banner_url, :avatar_url, :last_status_at, :status_series, :followers_count, :page_id
  attribute :series_relationships, if: :instance_options?

  has_many :status_series, serializer: REST::StatusSeriesSerializer, if: :with_statuses?

  def with_statuses?
    instance_options[:with_statuses]
  end

  def status_series
    object.status_series.last(5)
  end

  def banner_url
    full_asset_url(object.banner.url(:original)) if object.banner_file_name
  end

  def avatar_url
    full_asset_url(object.avatar.url(:original)) if object.avatar_file_name
  end

  def series_relationships
    {
      follow_series: !instance_options[:series_relationships].follow_series[object.id].nil?,
    }
  end

  def instance_options?
    !instance_options[:series_relationships].nil? && instance_options[:series_relationships].instance_of?(SeriesRelationshipsPresenter)
  end

  def page_id
    object.page_id.to_s
  end
end
