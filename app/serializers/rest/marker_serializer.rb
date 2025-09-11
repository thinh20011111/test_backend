# frozen_string_literal: true

class REST::MarkerSerializer < ActiveModel::Serializer
  attributes :last_read_id, :version, :updated_at
  attribute :unseen, if: :notifications?

  def last_read_id
    object.last_read_id.to_s
  end

  def notifications?
    object.timeline == 'notifications'
  end

  def unseen
    Notification.where('id > ?', object.last_read_id).where(account_id: object.user.account_id).count
  end

  def version
    object.lock_version
  end
end
