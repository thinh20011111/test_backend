# frozen_string_literal: true

class CommentFeed < Feed
  def initialize(account)
    @account = account
    super(:comment, account.id)
  end

  def regenerating?
    redis.exists?("account:#{@account.id}:regeneration")
  end
end
