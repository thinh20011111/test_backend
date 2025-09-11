# frozen_string_literal: true

class REST::Admin::Lightweight::GroupSerializer < ActiveModel::Serializer
  attributes :id, :title, :member_count, :is_private, :is_visible, :inactivate_reason,
             :group_status_alerts_count, :group_reported_statuses_count, :group_pending_statuses_count, :created_at, :updated_at

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  def id
    object.id.to_s
  end
end
