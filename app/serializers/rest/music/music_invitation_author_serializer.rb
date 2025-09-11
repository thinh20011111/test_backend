# frozen_string_literal: true

class REST::Music::MusicInvitationAuthorSerializer < ActiveModel::Serializer

  attributes :id, :created_at
  belongs_to :music, serializer: REST::Lightweight::MusicSerializer

end
