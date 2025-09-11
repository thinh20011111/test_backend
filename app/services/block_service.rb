# frozen_string_literal: true

class BlockService < BaseService
  include Payloadable
  include AccountSync

  def call(account, target_account)
    return if account.id == target_account.id

    FriendshipRequest.where(account: account, target_account: target_account, status: :pending).destroy_all
    FriendshipRequest.where(account: target_account, target_account: account, status: :pending).destroy_all

    Friendship.where(account: account, target_account: target_account).destroy_all
    Friendship.where(account: target_account, target_account: account).destroy_all
    SearchHistory.where(account: account, entity_id: target_account.id).destroy_all

    UnfollowService.new.call(account, target_account) if account.following?(target_account)
    UnfollowService.new.call(target_account, account) if target_account.following?(account)
    RejectFollowService.new.call(target_account, account) if target_account.requested?(account)

    block = account.block!(target_account)
    body = {
      "account_id": target_account.id,
    }
    sync_api_marketplace(body, account, 'sync_block_user_marketplace')
    BlockWorker.perform_async(account.id, target_account.id)
    BlockMessage.where(account: account, target_account: target_account).first_or_create
    payload = {
      "message": {
        "msg": 'method',
        "id": '65',
        "method": 'blockUser',
        "params": [
          {
            "rid": [account.id, target_account.id].sort.join('').to_s,
            "blocked": target_account.id.to_s,
          },
        ],
      }.to_json,
    }

    sync_api_chat(payload, account, 'block_account')
    create_notification(block) if !target_account.local? && target_account.activitypub?
    block
  end

  private

  def create_notification(block)
    ActivityPub::DeliveryWorker.perform_async(build_json(block), block.account_id, block.target_account.inbox_url)
  end

  def build_json(block)
    Oj.dump(serialize_payload(block, ActivityPub::BlockSerializer))
  end
end
