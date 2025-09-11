# frozen_string_literal: true

class RecruitSuggestion < Suggestion
  def initialize(account)
    @account = account
    super(:recruit, account.id, false)
  end

  def regenerating?
    redis.exists?("account:#{@account.id}:regeneration")
  end
end
