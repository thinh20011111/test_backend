# == Schema Information
#
# Table name: report_violation_attachments
#
#  id                  :bigint(8)        not null, primary key
#  report_violation_id :bigint(8)
#  media_attachment_id :bigint(8)
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#
class ReportViolationAttachment < ApplicationRecord
    belongs_to :report_violation 
    belongs_to :media_attachment
end
