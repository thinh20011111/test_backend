# frozen_string_literal: true

class REST::Music::ListPlaylistSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :name, :status, :note, :views_count, :musics_count, :description, :created_by_admin

end
