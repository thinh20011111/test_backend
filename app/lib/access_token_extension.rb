# frozen_string_literal: true

module AccessTokenExtension
  extend ActiveSupport::Concern

  included do
    after_commit :push_to_streaming_api
    after_create :sync_token_with_external_api
  end

  def revoke(clock = Time)
    update(revoked_at: clock.now.utc)
  end

  def push_to_streaming_api
    $redis.publish("timeline:access_token:#{id}", Oj.dump(event: :kill)) if revoked? || destroyed?
  end

  def sync_token_with_external_api
    user = User.find_by(id: resource_owner_id)
    user.account.update_user
    user.account.sync_marketplace
  end
end
