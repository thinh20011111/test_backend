# frozen_string_literal: true

class REST::Music::AuthorSerializer < ActiveModel::Serializer

  attributes :id, :created_at
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer

end
