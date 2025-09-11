# frozen_string_literal: true

class REST::Lightweight::LiteMusicSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :name, :views_count, :page_owner_id
  attribute :music_relationship, if: :instance_options?

  belongs_to :media, serializer: REST::Lightweight::MediaAttachmentWithoutStatusSerializer
  belongs_to :page_owner, serializer: REST::Lightweight::LitePageSerializer
  belongs_to :banner, serializer: REST::Lightweight::MediaAttachmentWithoutStatusSerializer

  def music_relationship
    {
      author_music: !instance_options[:music_relationships].author_music[object.id].nil?,
      invitation_author_music: !instance_options[:music_relationships].invitation_author_music[object.id].nil?,
    }
  end

  def instance_options?
    !instance_options[:music_relationships].nil? && instance_options[:music_relationships].instance_of?(MusicRelationshipsPresenter)
  end
end
