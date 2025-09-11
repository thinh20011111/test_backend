# frozen_string_literal: true

class REST::FavouriteSerializer < ActiveModel::Serializer
  attributes :id, :custom_vote_type, :status_id
  attribute :suggested_by, if: :show_suggested_by?

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :page, serializer: REST::Lightweight::LitePageSerializer

  def status_id
    object.status_id.to_s
  end
  def show_suggested_by?
    !object.suggested_by.nil?
  end
end
