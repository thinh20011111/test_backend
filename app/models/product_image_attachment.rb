# == Schema Information
#
# Table name: product_image_attachments
#
#  id            :bigint(8)        not null, primary key
#  product_id    :bigint(8)
#  attachment_id :bigint(8)
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
class ProductImageAttachment < ApplicationRecord
  belongs_to :product
  belongs_to :attachment, class_name: 'MediaAttachment', foreign_key: 'attachment_id', optional: true
end
