# frozen_string_literal: true

class REST::Music::MusicCategoryDetailSerializer < ActiveModel::Serializer
  attributes :id, :text, :color, :avatar_url, :banner_url
  has_many :playlists, serializer: REST::Music::PlaylistSerializer
end
