# frozen_string_literal: true

class UnfollowPageService < BaseService
  include Payloadable

  # Unfollow and notify the remote user
  # @param [Account] source_account Where to unfollow from
  # @param [Page] page Which to unfollow
  # @param [Hash] options
  # @option [Boolean] :skip_unmerge
  def call(source_account, page)
    @source_account = source_account
    @page = page

    unfollow!
  end

  private

  def unfollow!
    Rails.cache.delete_matched("page_relationship:#{@source_account[:id]}:#{@page[:id]}")
    follow = PageFollow.find_by(account: @source_account, page: @page)
    UnmergePageWorker.perform_async(@page.id, @source_account.id)
    return unless follow
    Notification.where(activity: follow).destroy_all
    follow.destroy!
    EntityProducer.call({ account: @source_account[:id], entity_id: @page[:id], entity_type: 'page', action: 'unread' }) if @page.push_gorse?
    # create_notification(follow) if !@page.local? && @page.activitypub?
    # create_reject_notification(follow) if @page.local? && !@source_account.local? && @source_account.activitypub?


    follow
  end

  # def create_notification(follow)
  #   ActivityPub::DeliveryWorker.perform_async(build_json(follow), follow.account_id, follow.page.inbox_url)
  # end

  # def create_reject_notification(follow)
  #   ActivityPub::DeliveryWorker.perform_async(build_reject_json(follow), follow.page_id, follow.account.inbox_url)
  # end

  # def build_json(follow)
  #   Oj.dump(serialize_payload(follow, ActivityPub::UndoFollowSerializer))
  # end

  # def build_reject_json(follow)
  #   Oj.dump(serialize_payload(follow, ActivityPub::RejectFollowSerializer))
  # end
end
