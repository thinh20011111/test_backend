# frozen_string_literal: true

class Scheduler::BirthdayNotificationScheduler
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  include Redisable

  sidekiq_options retry: 0

  def perform
    date = Time.zone.now.day.to_i
    month = Time.zone.now.month.to_i
    Account.includes(account_general_information: :account_display_fields).where(account_display_fields: { field: %w(birth_date birth_month), visibility: [:public, :friend] })
           .where(account_general_informations: { birth_date: date, birth_month: month })
           .select(:id)
           .reorder(nil)
           .find_in_batches do |list_accounts|
      if list_accounts.present?
        list_accounts.each do |account|
          # LocalNotificationWorker.push_bulk(account.friendships.pluck(:account_id)) do |follower|
          #   [follower, account.id, account.class.name, :friend_birthday]
          # end
          account.friendships.pluck(:account_id).each do |follower|
            LocalNotificationProducer.call({ receiver_account_id: follower, activity_id: account.id, activity_class_name: account.class.name, type: :friend_birthday })
          end
        end
      end
    end
  end
end
