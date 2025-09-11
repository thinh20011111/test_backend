# frozen_string_literal: true

class REST::Lightweight::StatusSeriesSerializer < ActiveModel::Serializer
  attributes :id, :content, :visibility, :post_type, :favourites_count, :view_3s, :favourites_count, :reactions, :replies_total

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :page, serializer: REST::Lightweight::PageSerializer
  
  has_many :media_attachments, serializer: REST::Lightweight::MediaAttachmentWithoutStatusSerializer

  def id
    object.id.to_s
  end
end
