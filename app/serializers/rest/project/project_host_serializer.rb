# frozen_string_literal: true

class REST::Project::ProjectHostSerializer < ActiveModel::Serializer
  attributes :created_at, :updated_at, :id
  belongs_to :account, serializer: REST::AccountSerializer
  belongs_to :page_owner, serializer: REST::Page::PageSerializer

  def id
    object.id.to_s
  end
end
