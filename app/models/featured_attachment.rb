# == Schema Information
#
# Table name: featured_attachments
#
#  id                          :bigint(8)        not null, primary key
#  account_featured_content_id :bigint(8)        not null
#  media_attachment_id         :bigint(8)        not null
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#
class FeaturedAttachment < ApplicationRecord
  include AttachmentLinkedConcern
  belongs_to :account_featured_content
  belongs_to :media_attachment
end
