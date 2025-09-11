# frozen_string_literal: true

class GroupFeed < Feed
  def initialize(account)
    @account = account
    super(:group, account.id, false)
  end

  def regenerating?
    redis.exists?("group:#{@account.id}:regeneration")
  end
end
