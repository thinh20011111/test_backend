# frozen_string_literal: true

class REST::History::FavouriteSerializer < ActiveModel::Serializer
  attributes :id, :custom_vote_type, :created_at, :updated_at
  belongs_to :status, serializer: REST::Lightweight::StatusSerializer
end
