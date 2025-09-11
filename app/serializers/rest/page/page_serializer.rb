# frozen_string_literal: true

class REST::Page::PageSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :title, :description, :description_html, :email, :address, :status, :shop_mall,
             :phone_number, :whatsapp_number, :website, :policy_link, :page_type, :page_purpose,
             :impressum, :products, :addition_information, :updated_at, :created_at,
             :like_count, :follow_count, :review_count, :page_relationship, :rating, :earn_money,
             :hours_type, :monitored_keywords, :is_published, :schedule, :temporary_hours_status,
             :differently_open_offerings, :button_key, :button_value, :username, :zip, :location, :score,
             :avatar_media, :place_id, :is_place, :identity_verification, :certified, :products_count

  attribute :page_relationship, if: :instance_options?
  attribute :bookmarked
  has_one :banner, serializer: REST::Lightweight::MediaAttachmentWithoutStatusSerializer
  has_one :request_change_title_page, serializer: REST::RequestChangeTitlePageSerializer
  has_many :page_categories, serializer: REST::Page::PageCategoriesSerializer
  belongs_to :province, serializer: REST::ProvinceSerializer
  belongs_to :district, serializer: REST::DistrictSerializer
  belongs_to :ward, serializer: REST::WardSerializer
  belongs_to :owner, key: :account_holder, serializer: REST::Lightweight::AccountSerializer
  belongs_to :report_violation, serializer: REST::Lightweight::ReportViolationSerializer
  has_one :status_identity_verification, serializer: REST::StatusBusinessVerificationSerializer, if: :business_page?
  has_one :status_earn_money, serializer: REST::StatusEarnMoneySerializer
  belongs_to :complain, serializer: REST::Lightweight::ComplainSerializer
  def id
    object.id.to_s
  end

  def bookmarked
    if instance_options && instance_options[:relationships]
      instance_options[:relationships].bookmarks_map[object.id] || false
    else
      current_user&.account&.page_bookmarked?(object)
    end
  end

  def avatar_media
    if object.place_id.nil?
      REST::Lightweight::MediaAttachmentWithoutStatusSerializer.new(object.avatar_media) unless object.avatar_media.nil?
    else
      REST::Lightweight::MediaAttachmentWithoutStatusSerializer.new(object.avatar_attachment) unless object.avatar_attachment.nil?
    end
  end

  def score
    object.score ? object.score.to_s : object.id.to_s
  end

  delegate :description, to: :object

  def description_html
    Formatter.instance.formatGroupDescription(object.description).strip
  end

  def url
    "/pages/#{object.id}"
  end

  # def location
  #   parse_wkt(object.location) if object.location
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
      page_block: !instance_options[:page_relationships].page_block[object.id].nil?,
      role: role,
    }
  end

  def instance_options?
    !instance_options[:page_relationships].nil? && instance_options[:page_relationships].instance_of?(PageRelationshipsPresenter)
  end

  def business_page?
    object.page_type == 'business'
  end

  # def parse_wkt(location)
  #   point = RGeo::Geographic.spherical_factory(srid: 4326).parse_wkt(location.to_s)
  #   {
  #     'lat': point.latitude,
  #     'lng': point.longitude,
  #   }
  # end
end
