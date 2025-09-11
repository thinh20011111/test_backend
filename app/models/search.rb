# frozen_string_literal: true

class Search < ActiveModelSerializers::Model
  attributes :accounts, :statuses, :hashtags, :pages, :groups, :musics, :playlists
end
