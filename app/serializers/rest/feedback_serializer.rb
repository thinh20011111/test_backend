# frozen_string_literal: true

class REST::FeedbackSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :status, :description, :feedback_type

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :feedback_category, serializer: REST::FeedbackCategorySerializer
  belongs_to :from_account, serializer: REST::Lightweight::AccountSerializer
  has_many :media_attachments, serializer: REST::Lightweight::MediaAttachmentSerializer

  def id
    object.id.to_s
  end

end
