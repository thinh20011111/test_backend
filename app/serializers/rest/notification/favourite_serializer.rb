# frozen_string_literal: true

class REST::Notification::FavouriteSerializer < ActiveModel::Serializer
  attributes :id, :custom_vote_type

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :page, serializer: REST::Lightweight::LitePageSerializer
  belongs_to :status, serializer: REST::Notification::StatusSerializer

end
