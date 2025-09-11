# frozen_string_literal: true

class REST::Music::MusicInvitationSerializer < ActiveModel::Serializer

  attributes :id, :status
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer

end
