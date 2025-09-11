# frozen_string_literal: true

class REST::SubStatusSerializer < ActiveModel::Serializer
  attributes :id, :created_at, :post_type, :favourites, :reblogs_count, :favourites_count, :replies_total, :reactions

  attribute :content, unless: :source_requested?
  attribute :text, if: :source_requested?
  attribute :viewer_reaction, if: :current_user?
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  has_many :media_attachments, serializer: REST::Lightweight::MediaAttachmentSerializer

  def id
    object.id.to_s
  end

  def media_attachments
    object.status_media
  end

  def favourites
    favourites = object.favourites.where(id: instance_options[:favourites].pluck(:id)).limited_favourites if instance_options[:favourites].present?
    if favourites.blank?
      favourites ||= object.favourites.reorder(id: :desc).limited_favourites
    else
      favourites[0].suggested_by = :friend
    end
    favourites
  end

  def source_requested?
    instance_options[:source_requested]
  end

  def current_user?
    !current_user.nil?
  end

  def viewer_reaction
    if instance_options && instance_options[:relationships]
      instance_options[:relationships].reactions_map[object.id] || nil
    else
      current_user.account.viewer_reaction?(object)
    end
  end
end
