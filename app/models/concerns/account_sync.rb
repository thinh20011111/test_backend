# frozen_string_literal: true

module AccountSync
  extend ActiveSupport::Concern

  def add_user_chat(payload)
    ChatSyncWorker.new.perform('sync_user_chat', payload.to_json, nil, nil)
  rescue
    ChatSyncWorker.perform_async('sync_user_chat', payload.to_json, nil, nil)
  end

  def update_user_chat(payload)
    ChatSyncWorker.new.perform('sync_user_chat', payload.to_json, nil, nil)
  rescue
    account = Account.find(payload[:_id])
    account.add_user
    ChatSyncWorker.perform_async('update_user_chat', payload.to_json, nil, nil)
  end

  def sync_user_marketplace(payload)
    system_token = ENV['TOKEN_MARKETPLACE']
    MarketplaceSyncWorker.new.perform('sync_user_marketplace', payload.to_json, system_token)
  rescue
    MarketplaceSyncWorker.perform_async('sync_user_marketplace', payload.to_json, system_token)
  end

  def sync_api_marketplace(payload, account, method_name)
    access_token = Doorkeeper::AccessToken.where(resource_owner_id: account.user.id, revoked_at: nil).first
    unless access_token.nil?
      MarketplaceSyncWorker.new.perform(method_name, payload.to_json, access_token.token)
    end
  rescue
    MarketplaceSyncWorker.perform_async(method_name, payload.to_json, access_token.token)
  end

  def sync_api_chat(payload, account, method_name)
    access_token = Doorkeeper::AccessToken.where(resource_owner_id: account.user.id, revoked_at: nil).first
    unless access_token.nil?
      ChatSyncWorker.new.perform(method_name, payload.to_json, access_token.token, account.user.id)
    end
  rescue
    ChatSyncWorker.perform_async(method_name, payload.to_json, access_token.token, account.user.id)
  end
end
