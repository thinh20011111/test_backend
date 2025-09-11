# frozen_string_literal: true

class REST::Notification::ReportSerializer < ActiveModel::Serializer

  attributes :id, :action_taken, :report_status, :comment, :report_category_id, :status_id
 
  def status_id
    if object.status_ids.length > 0
      object.status_ids[0]
    end
  end

  def id
    object.id.to_s
  end
end
