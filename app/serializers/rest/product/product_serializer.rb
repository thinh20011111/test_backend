# frozen_string_literal: true

class REST::Product::ProductSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :account_id, :title, :description, :brand, :visibility, :is_active, :rating, :rating_count, :sold, :pre_order, :condition,
             :days_to_ship, :followers_count, :weight_package, :length_package, :width_package, :height_package, :flash_sale_id, :size_chart_id,
             :created_at, :updated_at

  attribute :product_relationships, if: :instance_options?
  attribute :page_relationships, if: :page_instance_options?

  has_many :product_image_attachments, serializer: REST::Product::ProductImageAttachmentSerializer
  belongs_to :product_video, serializer: REST::Lightweight::MediaAttachmentSerializer
  belongs_to :product_category, serializer: REST::Product::DetailProductCategoriesSerializer
  belongs_to :brand, serializer: REST::Product::BrandSerializer
  belongs_to :page, serializer: REST::Lightweight::PageSerializer
  belongs_to :size_chart, serializer: REST::Marketplace::SizeChartSerializer
  belongs_to :bundle_deal, serializer: REST::Marketplace::BundleDealSerializer
  has_many :product_variants, serializer: REST::Product::ProductVariantSerializer
  has_many :product_options, serializer: REST::Product::ProductOptionSerializer
  has_many :product_attribute_informations, serializer: REST::Product::ProductAttributeInformationSerializer

  def id
    object.id.to_s
  end

  def account_id
    object.account_id.to_s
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

  def product_relationships
    {
      follow_product: !instance_options[:product_relationships].follow_product[object.id].nil?,
      host_product: !instance_options[:product_relationships].host_product[object.id].nil?,
    }
  end

  def instance_options?
    !instance_options[:product_relationships].nil? && instance_options[:product_relationships].instance_of?(ProductRelationshipsPresenter)
  end

  def page_relationships
    role = ''
    if !instance_options[:page_relationships].admin_page[object.page_id].nil?
      role = 'admin'
    elsif !instance_options[:page_relationships].moderator_page[object.page_id].nil?
      role = 'moderator'
    elsif !instance_options[:page_relationships].owner_page[object.page_id].nil?
      role = 'owner'
    end
    {
      following: !instance_options[:page_relationships].following_page[object.page_id].nil?,
      like: !instance_options[:page_relationships].like_page[object.page_id].nil?,
      role: role,
    }
  end

  def page_instance_options?
    !instance_options[:page_relationships].nil? && instance_options[:page_relationships].instance_of?(PageRelationshipsPresenter)
  end
end
