# frozen_string_literal: true

class AccountMomentSuggestion < Suggestion
  def initialize(account)
    @account = account
    super(:user_moment, account.id, false)
  end

  def regenerating?
    redis.exists?("account_moment:#{@account.id}:regeneration")
  end
end
