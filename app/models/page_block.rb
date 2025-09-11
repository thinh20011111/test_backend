# == Schema Information
#
# Table name: page_blocks
#
#  id                :bigint(8)        not null, primary key
#  page_id           :bigint(8)        not null
#  account_id        :bigint(8)        not null
#  target_account_id :bigint(8)        not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
class PageBlock < ApplicationRecord
  include AccountSync
  after_create :remove_relationship
  after_destroy :remove_block_chat
  after_commit :sync_marketplace
  after_commit :clear_relationship

  belongs_to :page
  belongs_to :account
  belongs_to :target_account, class_name: 'Account'
  validates :target_account_id, uniqueness: { scope: :page_id }
  
  def remove_relationship
    PageAccount.where(account: target_account, page_id: page_id).destroy_all
    PageInvitation.where(account: target_account, page_id: page_id).destroy_all
    PageInvitationFollow.where(account: target_account, page_id: page_id).destroy_all
    
    payload = {
      "roomId": "#{page_id}_#{target_account_id}",
      "checkBlock": true,  #Page block thì set bằng true, user block thì set bằng false
    }
    sync_api_chat(payload, account, 'block_page')
  end

  def sync_marketplace
    if page.page_purpose == 'sell_products' || page.page_purpose == 'sell_courses'
      body = {
        "id": page.id.to_s,
        "page_blocks": page.page_blocks,
        "has_page_blocks": true
      }
      sync_api_marketplace(body, account, 'sync_page_marketplace')
    end
  end

  def remove_block_chat
    payload = {
      "roomId": "#{page_id}_#{target_account_id}",
      "checkBlock": true,  #Page block thì set bằng true, user block thì set bằng false
    }
    sync_api_chat(payload, account, 'unblock_page')
  end

  def clear_relationship
    Rails.cache.delete_matched("page_relationship:#{target_account_id}:#{page_id}")
    Rails.cache.delete("exclude_page_ids_for:#{target_account_id}")
  end
end
