# frozen_string_literal: true

class UnblockService < BaseService
  include Payloadable
  include AccountSync

  def call(account, target_account)
    return unless account.blocking?(target_account)
    BlockMessage.where(account: account, target_account: target_account).destroy_all
    unblock = account.unblock!(target_account)
    body = {
      "account_id": target_account.id,
    }
    sync_api_marketplace(body, account, 'sync_unblock_user_marketplace')
    unless account.block_messages.where(target_account_id: target_account.id).exists?
      payload = {
        "message": {
          "msg": 'method',
          "id": '65',
          "method": 'unblockUser',
          "params": [
            {
              "rid": [account.id, target_account.id].sort.join('').to_s,
              "blocked": target_account.id.to_s,
            },
          ],
        }.to_json,
      }
      sync_api_chat(payload, account, 'unblock_account')
    end

    create_notification(unblock) if !target_account.local? && target_account.activitypub?
    unblock
  end

  private

  def create_notification(unblock)
    ActivityPub::DeliveryWorker.perform_async(build_json(unblock), unblock.account_id, unblock.target_account.inbox_url)
  end

  def build_json(unblock)
    Oj.dump(serialize_payload(unblock, ActivityPub::UndoBlockSerializer))
  end
end
