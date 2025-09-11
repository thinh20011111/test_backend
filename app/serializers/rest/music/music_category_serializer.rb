# frozen_string_literal: true

class REST::Music::MusicCategorySerializer < ActiveModel::Serializer
  attributes :id, :text, :color, :avatar_url, :banner_url, :code
end
