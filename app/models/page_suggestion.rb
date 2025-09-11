# frozen_string_literal: true

class PageSuggestion < Suggestion
  def initialize(account)
    @account = account
    super(:page, account.id, false)
  end

  def regenerating?
    redis.exists?("account:#{@account.id}:regeneration")
  end
end
