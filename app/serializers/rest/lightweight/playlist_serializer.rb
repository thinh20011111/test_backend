# frozen_string_literal: true

class REST::Lightweight::PlaylistSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :name, :status, :note, :views_count, :musics_count, :description, :created_by_admin
  has_many :music_category, serializer: REST::Music::MusicCategorySerializer
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :page_owner, serializer: REST::Lightweight::LitePageSerializer
  belongs_to :banner, serializer: REST::Lightweight::MediaAttachmentWithoutStatusSerializer

end
