# frozen_string_literal: true

class LivestreamFeed < Feed
  def initialize(account)
    @account = account
    super(:livestream, account.id, false)
  end

  def regenerating?
    redis.exists?("account:#{@account.id}:regeneration")
  end
end
