# frozen_string_literal: true

class EventSuggestion < Suggestion
  def initialize(account)
    @account = account
    super(:event, account.id, false)
  end

  def regenerating?
    redis.exists?("account:#{@account.id}:regeneration")
  end
end
