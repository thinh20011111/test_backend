# frozen_string_literal: true

class Scheduler::RemoveCacheVoucherScheduler
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options retry: 0

  def perform
    vouchers_code = Voucher.where(end_time: Time.zone.at(0)..Time.zone.now).pluck(:code)
    vouchers_code&.each do |code|
      $redis.del("voucher:#{code}")
    end
  end
end
