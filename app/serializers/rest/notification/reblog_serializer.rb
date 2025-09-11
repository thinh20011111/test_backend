# frozen_string_literal: true

class REST::Notification::ReblogSerializer < ActiveModel::Serializer
  attributes :id, :content, :reblogers_count, :post_type
  
  def id
    object.id.to_s
  end
end
