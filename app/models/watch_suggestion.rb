# frozen_string_literal: true

class WatchSuggestion < Suggestion
  def initialize(account)
    @account = account
    super(:watch, account.id, false)
  end

  def regenerating?
    redis.exists?("account:#{@account.id}:regeneration")
  end
end
