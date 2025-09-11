# frozen_string_literal: true

class REST::Notification::CommentThreadSerializer < ActiveModel::Serializer
  attributes :id, :created_at, :status_id,
             :commenters_count

  def id
    object.id.to_s
  end

  def status_id
    object.status_id.to_s
  end

  def in_reply_to_id
    object.in_reply_to_id&.to_s
  end
end
