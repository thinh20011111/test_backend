# frozen_string_literal: true

class FriendFeed < Feed
  def initialize(account)
    @account = account
    super(:friend, account.id, false)
  end

  def regenerating?
    redis.exists?("account:#{@account.id}:regeneration")
  end
end
