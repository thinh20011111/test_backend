# == Schema Information
#
# Table name: page_accounts
#
#  id          :bigint(8)        not null, primary key
#  page_id     :bigint(8)        not null
#  account_id  :bigint(8)        not null
#  role        :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  added_by_id :bigint(8)
#  score       :integer          default(0)
#
class PageAccount < ApplicationRecord
  include Paginable
  include AccountSync
  enum role: {
    admin: 'admin',
    moderator: 'moderator',
    owner: 'owner',
  }
  after_create :add_member
  after_commit :sync_marketplace

  after_commit :remove_relationship
  before_destroy :remove_member

  belongs_to :page
  belongs_to :account
  belongs_to :added_by, class_name: 'Account', optional: true

  validates :account_id, uniqueness: { scope: :page_id }

  def remove_relationship
    Rails.cache.delete_matched("page_relationship:#{account_id}:#{page_id}")
  end

  def add_member
    return unless page&.account.present?
    
    role_chat = if role == 'admin' || role == 'owner'
                  'owner'
                else
                  'member'
                end
   
    payload = {
      "teamId": page_id.to_s, 
      "members": [{ "userId": account_id.to_s, "roles": [role_chat]}]
    }
    
    begin
      sync_api_chat(payload, page.account, 'add_team_member')
    rescue => e
      Rails.logger.error("Failed to add team member: #{e.message}")
      # Fallback: Try with system token or queue for later retry
      ChatSyncWorker.perform_async('add_team_member', payload.to_json, page.account.access_token, page.account.user_id_chat)
    end
  end

  def remove_member
    payload = {
      "teamId": page_id.to_s,
      "userId": account_id.to_s,
    }
    sync_api_chat(payload, page.account, 'remove_team_member')
  end

  def sync_marketplace
    if page.page_purpose == 'sell_products' || page.page_purpose == 'sell_courses'
      body = {
        "id": page.id.to_s,
        "page_accounts": page.page_accounts,
      }
      sync_api_marketplace(body, account, 'sync_page_marketplace')
    end
  end
end
