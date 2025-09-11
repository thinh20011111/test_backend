# frozen_string_literal: true

class REST::BookmarkCollectionSerializer < ActiveModel::Serializer
  attributes :id, :account_id, :name, :created_at, :updated_at

  def id
    object.id.to_s
  end

  def account_id
    object.account_id.to_s
  end

end
