# frozen_string_literal: true

class REST::MentionSerializer < ActiveModel::Serializer
  attributes :id, :status_id, :account_id, :silent, :mentions_status

  def status_id
    object.status_id.to_s
  end

  def account_id
    object.account_id.to_s
  end
end
  