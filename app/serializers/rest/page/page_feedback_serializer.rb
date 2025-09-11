# frozen_string_literal: true

class REST::Page::PageFeedbackSerializer < ActiveModel::Serializer
  attributes :content, :rating, :id
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
end
