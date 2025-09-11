# == Schema Information
#
# Table name: complain_attachments
#
#  id                  :bigint(8)        not null, primary key
#  complain_id         :bigint(8)
#  media_attachment_id :bigint(8)
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#
class ComplainAttachment < ApplicationRecord
    belongs_to :media_attachment
end
