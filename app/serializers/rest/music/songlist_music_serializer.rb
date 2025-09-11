# frozen_string_literal: true

class REST::Music::SonglistMusicSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :position
  belongs_to :music, serializer: REST::Music::MusicSerializer

end
