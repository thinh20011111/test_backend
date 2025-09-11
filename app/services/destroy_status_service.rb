# frozen_string_literal: true

class DestroyStatusService < BaseService
  include Authorization
  include Payloadable

  # @param [Status] reblogged_status Status to be reblogged

  def call(status)
    @status = status
    @status.discard
    RemovalWorker.perform_async(@status.id, immediate: true)
    @status.account.statuses_count = @status.account.statuses_count - 1

    @status.replies.each do |child1|
      child1.replies.each do |child2|
        child2.discard
        RemovalCommentWorker.perform_async(child2.id, immediate: true)
        child2.account.statuses_count = @status.account.statuses_count - 1
      end
      child1.reload
      child1.discard
      RemovalCommentWorker.perform_async(child1.id, immediate: true)
      child1.account.statuses_count = @status.account.statuses_count - 1
    end

    ScheduledStatus.where(status: @status).destroy_all
    if @status&.thread&.thread
      @status = @status&.thread&.thread
    elsif @status.thread
      @status = @status.thread
    end
  end

  private

  def call_back_destroy
    @status.page&.decrement(:statuses_count) if @status.page?
    @status.group&.decrement(:statuses_count)  if @status.group?
    @status.event&.decrement(:statuses_count)  if @status.event?

    @status.account&.decrement_count!(:statuses_count)
    thread = @status.thread
    reblog = @status.reblog
    reblog&.decrement_count!(:reblogs_count) if @status.reblog?

    thread&.decrement_count!(:replies_count)

    if !thread.nil? && !thread&.thread.nil?
      thread&.thread&.decrement_count!(:replies_total)
      thread&.decrement_count!(:replies_total)
    else
      thread&.decrement_count!(:replies_total, 1 + (@status.status_stat.replies_count || 0))
    end
  end
end
