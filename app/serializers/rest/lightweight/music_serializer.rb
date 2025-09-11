# frozen_string_literal: true

class REST::Lightweight::MusicSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :name, :views_count
  attribute :music_relationship, if: :instance_options?

  belongs_to :page_owner, serializer: REST::Lightweight::LitePageSerializer
  belongs_to :media, serializer: REST::Lightweight::MediaAttachmentSerializer
  belongs_to :banner, serializer: REST::Lightweight::MediaAttachmentSerializer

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
