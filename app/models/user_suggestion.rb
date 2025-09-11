# frozen_string_literal: true

class UserSuggestion < Suggestion
  def initialize(account)
    @account = account
    super(:user, account.id, false)
  end

  def regenerating?
    redis.exists?("account:#{@account.id}:regeneration")
  end
end
