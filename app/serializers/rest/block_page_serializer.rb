# frozen_string_literal: true

class REST::BlockPageSerializer < ActiveModel::Serializer
  attributes :created_at, :id
  belongs_to :page, serializer: REST::Lightweight::PageSerializer
end
