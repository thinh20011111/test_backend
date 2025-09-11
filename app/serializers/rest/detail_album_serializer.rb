# frozen_string_literal: true

class REST::DetailAlbumSerializer < ActiveModel::Serializer

  attributes :id, :title, :description, :visibility, :media_count, :statuses_count, :created_at, :category, :account_id
  belongs_to :page,   serializer: REST::Lightweight::LitePageSerializer
  belongs_to :group, serializer: REST::Lightweight::GroupSerializer
  has_one :media_attachment, serializer: REST::MediaAttachmentSerializer

  def account_id
    object.account_id.to_s
  end
end
