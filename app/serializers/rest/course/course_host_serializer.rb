# frozen_string_literal: true

class REST::Course::CourseHostSerializer < ActiveModel::Serializer
  attributes :created_at, :updated_at
  belongs_to :account, serializer: REST::AccountSerializer
  belongs_to :page_owner, serializer: REST::Page::PageSerializer
end
