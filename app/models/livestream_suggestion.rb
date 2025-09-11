# frozen_string_literal: true

class LivestreamSuggestion < Suggestion
  def initialize(account, type = :livestream)
    @account = account
    super(type, account.id, false)
  end

  def regenerating?
    redis.exists?("account:#{@account.id}:regeneration")
  end
end
