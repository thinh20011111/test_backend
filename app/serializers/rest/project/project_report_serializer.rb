# frozen_string_literal: true

class REST::Project::ProjectReportSerializer < ActiveModel::Serializer
  attributes :id, :note
  belongs_to :account, serializer: REST::AccountSerializer
  belongs_to :project, serializer: REST::Project::ProjectSerializer
  belongs_to :report_category, serializer: REST::ReportCategorySerializer
  def id
    object.id.to_s
  end
end
