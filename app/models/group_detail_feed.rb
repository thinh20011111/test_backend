# frozen_string_literal: true

class GroupDetailFeed < Feed
  def initialize(account, group)
    @account = account
    super("group:#{group.id}", account.id, false)
  end

  def regenerating?
    redis.exists?("group:#{@account.id}:regeneration")
  end
end
