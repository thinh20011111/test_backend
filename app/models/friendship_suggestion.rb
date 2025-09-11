# frozen_string_literal: true

class FriendshipSuggestion < Suggestion
  def initialize(account)
    @account = account
    super(:friendship, account.id, false)
  end

  def regenerating?
    redis.exists?("account:#{@account.id}:regeneration")
  end
end
