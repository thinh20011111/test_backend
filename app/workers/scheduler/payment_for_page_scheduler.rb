# frozen_string_literal: true

class Scheduler::PaymentForPageScheduler
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options retry: 0

  def perform
    list_order.reorder(nil).find_each do |order|
      page = Page.find_by!(id: order.page_id)
      target_account = page.page_accounts.where(role: :admin).first
      target_account_balance = AccountBalance.find_by!(account_id: target_account.account_id)
      target_account_balance.with_lock do
        target_account_balance.pending_balance -= order.order_total
        target_account_balance.balance += order.order_total
        target_account_balance.save!
      end
      order.update!(status: :finish)
    end
  end

  private

  def list_order
    Order.order(id: :desc)
         .where(status: 'delivered', payment_status: 'paid')
         .where('delivered_time < ?', 7.days.ago)
  end
end
