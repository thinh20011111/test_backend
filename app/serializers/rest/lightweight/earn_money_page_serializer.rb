# frozen_string_literal: true

class REST::Lightweight::EarnMoneyPageSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :title, :username, :avatar_media, :location, :rating_product_count, :earn_money, :identity_verification,
             :certified, :like_count, :follow_count, :products_count, :rating, :page_type, :page_purpose, :shop_mall, :status,
             :page_status_alerts_count, :count_approval_products, :approval_time, :count_return_products, :pending_identity, :count_report, :address
  has_many :page_categories, serializer: REST::Page::PageCategoriesSerializer
  attribute :page_relationship, if: :instance_options?
  has_one :banner, serializer: REST::Lightweight::MediaAttachmentWithoutStatusSerializer
  belongs_to :owner, key: :account_holder, serializer: REST::Lightweight::EarnMoneyAccountSerializer
  has_one :page_identity_verification, serializer: REST::Page::PageEarnMoneySerializer

  def id
    object.id.to_s
  end

  def avatar_media
    if object.place_id.nil?
      REST::Lightweight::MediaAttachmentWithoutStatusSerializer.new(object.avatar_media) unless object.avatar_media.nil?
    else
      REST::Lightweight::MediaAttachmentWithoutStatusSerializer.new(object.avatar_attachment) unless object.avatar_attachment.nil?
    end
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

  def page_relationship
    role = ''
    if !instance_options[:page_relationships].admin_page[object.id].nil?
      role = 'admin'
    elsif !instance_options[:page_relationships].moderator_page[object.id].nil?
      role = 'moderator'
    elsif !instance_options[:page_relationships].owner_page[object.id].nil?
      role = 'owner'
    end
    {
      following: !instance_options[:page_relationships].following_page[object.id].nil?,
      like: !instance_options[:page_relationships].like_page[object.id].nil?,
      block_page: !instance_options[:page_relationships].block_page[object.id].nil?,
      role: role,
    }
  end

  def instance_options?
    !instance_options[:page_relationships].nil? && instance_options[:page_relationships].instance_of?(PageRelationshipsPresenter)
  end
end
