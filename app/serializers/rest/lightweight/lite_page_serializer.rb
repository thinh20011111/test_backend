# frozen_string_literal: true

class REST::Lightweight::LitePageSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :title, :username, :avatar_media, :follow_count, :rating_product_count, :earn_money, :identity_verification,
             :certified, :like_count, :follow_count, :products_count, :rating, :page_type, :page_purpose
  attribute :page_relationship, if: :instance_options?

  def id
    object.id.to_s
  end

  def avatar_media
    if object.place_id.nil?
      REST::Lightweight::MediaAttachmentWithoutStatusSerializer.new(object.avatar_media) unless object.avatar_media.nil?
    else
      REST::Lightweight::MediaAttachmentWithoutStatusSerializer.new(object.avatar_attachment) unless object.avatar_attachment_id.nil?
    end
  end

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
