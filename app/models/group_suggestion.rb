# frozen_string_literal: true

class GroupSuggestion < Suggestion
  def initialize(account)
    @account = account
    super(:group, account.id, false)
  end

  def regenerating?
    redis.exists?("account:#{@account.id}:regeneration")
  end
end
