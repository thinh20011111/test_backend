# frozen_string_literal: true

class REST::ReportSerializer < ActiveModel::Serializer
  attributes :id, :action_taken, :report_status, :comment, :report_category_id, :report_status, :created_at, :updated_at
  belongs_to :statuses, serializer: REST::Lightweight::StatusSerializer
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :report_category, serializer: REST::ReportCategorySerializer
  belongs_to :account_approve, serializer: REST::Lightweight::AccountApproveSerializer

  def id
    object.id.to_s
  end

  def statuses
    Status.find_by(id: object[:status_ids].first)
  end
end
