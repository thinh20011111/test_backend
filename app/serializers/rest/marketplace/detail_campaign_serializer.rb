# frozen_string_literal: true

class REST::Marketplace::DetailCampaignSerializer < ActiveModel::Serializer
  attributes :id, :account_id, :title, :start_date, :due_date, :status, :position, :description, :campaign_type, :created_at, :updated_at

  belongs_to :first_banner, serializer: REST::Lightweight::MediaAttachmentSerializer
  belongs_to :second_banner, serializer: REST::Lightweight::MediaAttachmentSerializer
  belongs_to :third_banner, serializer: REST::Lightweight::MediaAttachmentSerializer
  has_many :flash_sales, serializer: REST::Marketplace::FlashSaleSerializer

  def id
    object.id.to_s
  end

  def account_id
    object.account_id.to_s
  end
end
