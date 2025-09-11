# frozen_string_literal: true

class UnfavouriteService < BaseService
  include Payloadable

  def call(account, status)
    favourite = Favourite.find_by!(account: account, status: status)
    logger = Logger.new('log/unfavourite.log')
    ActiveRecord::Base.transaction do
      count = Favourite.where(id: favourite.id).delete_all
      logger.info("#{favourite.id} #{favourite.account_id} #{favourite.status_id} #{favourite.created_at} #{status.favourites_count} #{count}")
      raise ActiveRecord::Rollback if count != 1
      favourite.destroy_callback

      Notification.where(activity: favourite).destroy_all

      Favourite.delete(favourite.id)

      # StatusesIndex.import(status)
    end
    # create_notification(favourite) if !status.account.local? && status.account.activitypub?
    favourite
  end

  private

  def create_notification(favourite)
    status = favourite.status
    ActivityPub::DeliveryWorker.perform_async(build_json(favourite), favourite.account_id, status.account.inbox_url)
  end

  def build_json(favourite)
    Oj.dump(serialize_payload(favourite, ActivityPub::UndoLikeSerializer))
  end
end
