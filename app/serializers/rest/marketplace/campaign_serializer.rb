# frozen_string_literal: true

class REST::Marketplace::CampaignSerializer < ActiveModel::Serializer
  attributes :id, :account_id, :title, :start_date, :due_date, :status, :position, :description, :campaign_type, :created_at, :updated_at

  belongs_to :first_banner, serializer: REST::Lightweight::MediaAttachmentSerializer

  def id
    object.id.to_s
  end

  def account_id
    object.account_id.to_s
  end
end
