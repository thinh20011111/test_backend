# frozen_string_literal: true

class REST::Notification::ThreadSerializer < ActiveModel::Serializer
  attributes :id, :content, :in_reply_to_id, :commenters_count, :post_type

  def id
    object.id.to_s
  end
end
