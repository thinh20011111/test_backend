# == Schema Information
#
# Table name: project_reports
#
#  id                 :bigint(8)        not null, primary key
#  project_id         :bigint(8)        not null
#  account_id         :bigint(8)        not null
#  report_category_id :bigint(8)        not null
#  note               :text
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#
class ProjectReport < ApplicationRecord
  belongs_to :account
  belongs_to :project
  belongs_to :report_category
end
