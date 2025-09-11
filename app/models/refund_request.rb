# == Schema Information
#
# Table name: refund_requests
#
#  id                :bigint(8)        not null, primary key
#  account_id        :bigint(8)
#  order_id          :bigint(8)
#  media_id          :bigint(8)
#  image_1_id        :bigint(8)
#  image_2_id        :bigint(8)
#  image_3_id        :bigint(8)
#  status            :string
#  shop_comfirm      :string
#  buyer_description :string
#  shop_description  :string
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
class RefundRequest < ApplicationRecord
  include Paginable
  include Cacheable
  include AttachmentLinkedConcern

  belongs_to :order
  belongs_to :account
  belongs_to :media, class_name: 'MediaAttachment', foreign_key: 'media_id', optional: true, dependent: :destroy
  belongs_to :image_1, class_name: 'MediaAttachment', foreign_key: 'image_1_id', optional: true, dependent: :destroy
  belongs_to :image_2, class_name: 'MediaAttachment', foreign_key: 'image_2_id', optional: true, dependent: :destroy
  belongs_to :image_3, class_name: 'MediaAttachment', foreign_key: 'image_3_id', optional: true, dependent: :destroy

  enum shop_comfirm: {
    waiting: 'waiting',
    comfirmed: 'comfirmed',
    unconfirmed: 'unconfirmed',
  }
  enum status: {
    pending: 'pending',
    rejected: 'rejected',
    approved: 'approved',
  }

  private

  def attachment_linked_media_ids
    [media_id, image_1_id, image_2_id, image_3_id].compact
  end
end
