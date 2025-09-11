# frozen_string_literal: true

class ProjectReportService < BaseService
  def call(source_account, project, options = {})
    @source_account = source_account
    @project        = project
    @options        = options

    create_report!
    @report
  end

  private

  def create_report!
    @report = ProjectReport.create!(
      project: @project,
      account: @source_account,
      note: @options[:note],
      report_category_id: @options[:report_category_id]
    )
  end

end
