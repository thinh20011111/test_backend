# frozen_string_literal: true

class MomentFeed < Feed
  def initialize(account)
    @account = account
    super(:moment, account.id, false)
  end

  def regenerating?
    redis.exists?("account:#{@account.id}:regeneration")
  end
end
