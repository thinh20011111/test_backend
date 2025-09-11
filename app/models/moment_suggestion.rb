# frozen_string_literal: true

class MomentSuggestion < Suggestion
  def initialize(account)
    @account = account
    super(:moment, account.id, true)
  end

  def regenerating?
    redis.exists?("account:#{@account.id}:regeneration")
  end
end
