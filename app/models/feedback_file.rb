# == Schema Information
#
# Table name: feedback_files
#
#  id                  :bigint(8)        not null, primary key
#  feedback_id         :bigint(8)        not null
#  media_attachment_id :bigint(8)        not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#
class FeedbackFile < ApplicationRecord
  include AttachmentLinkedConcern
  belongs_to :media_attachment, optional: true
  belongs_to :feedback, optional: true
end
