# == Schema Information
#
# Table name: block_pages
#
#  id         :bigint(8)        not null, primary key
#  page_id    :bigint(8)        not null
#  account_id :bigint(8)        not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class BlockPage < ApplicationRecord
  include Paginable
  include AccountSync
  after_commit :remove_relationship
  after_destroy :remove_block_chat
  after_create :add_block_chat
  after_commit :sync_marketplace
  after_commit :remove_from_suggest
  validates :page_id, uniqueness: { scope: :account_id }
  belongs_to :account
  belongs_to :page

  def remove_relationship
    Rails.cache.delete_matched("page_relationship:#{account_id}:#{page_id}")
    Rails.cache.delete("exclude_page_ids_for:#{account_id}")
  end

  def add_block_chat
    payload = {
      "roomId": "#{page_id}_#{account_id}",
      "checkBlock": false,  #Page block thì set bằng true, user block thì set bằng false
    }
    sync_api_chat(payload, account, 'block_page')
  end
  
  def remove_block_chat
    payload = {
      "roomId": "#{page_id}_#{account_id}",
      "checkBlock": false,  #Page block thì set bằng true, user block thì set bằng false
    }
    sync_api_chat(payload, account, 'unblock_page')
  end

  def sync_marketplace
    if page.page_purpose == 'sell_products' || page.page_purpose == 'sell_courses'
      body = {
        "id": page.id.to_s,
        "block_pages": page.block_pages,
        "has_block_pages": true
      }
      sync_api_marketplace(body, account, 'sync_page_marketplace')
    end
  end
  
  def remove_from_suggest
    Distribution.where(entity_id: self.page.id, account_id: account_id).destroy_all
  end
end
