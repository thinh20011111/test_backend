# frozen_string_literal: true

class ProjectSuggestion < Suggestion
  def initialize(account)
    @account = account
    super(:project, account.id, false)
  end

  def regenerating?
    redis.exists?("account:#{@account.id}:regeneration")
  end
end
