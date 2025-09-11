# frozen_string_literal: true

class REST::SearchHistorySerializer < ActiveModel::Serializer
  attributes :id, :account_id, :keyword, :entity_id, :entity_type, :name, :username, :image_url, :search_type, :updated_at

  belongs_to :target_account, if: :account_type?, serializer: REST::Lightweight::AccountSerializer
  belongs_to :page, if: :page_type?, serializer: REST::Lightweight::PageSerializer
  belongs_to :group, if: :group_type?, serializer: REST::GroupSerializer
  belongs_to :music, if: :music_type?, serializer: REST::Music::MusicSerializer

  def entity_id
    object.entity_id.to_s
  end

  def account_id
    object.account_id.to_s
  end

  def name
    object.entity[:display_name] || object.entity[:title] if object.entity_type && object.entity_id && object.entity.present?
  end

  def username
    object.entity[:username] if object.entity_type && object.entity_id && object.entity.present?
  end

  def image_url
    if object.entity_type && object.entity_id && object.entity.present?
      if [Account, Page].include?(object.entity.class)
        object.entity.avatar_media&.show_url
      elsif [Group, Music].include?(object.entity.class)
        object.entity.banner&.show_url
      end
    end
  end

  def subname
    if object.entity_type && object.entity_id && object.entity.present?
      if Account == object.entity.class 
        'Bạn bè' if instance_options[:account_relationships]&.friend[object.entity_id]
      elsif Page == object.entity.class
        [object.entity.page_categories[0]&.text, object.entity.address].join(', ')
      elsif Group == object.entity.class
        'Nhóm của bạn' if instance_options[:group_relationships]&.member_map[object.entity_id]
      end
    end
  end

  def page_type?
    object.entity_type == 'Page'
  end

  def account_type?
    object.entity_type == 'Account'
  end

  def group_type?
    object.entity_type == 'Group'
  end

  def music_type?
    object.entity_type == 'Music'
  end
end
