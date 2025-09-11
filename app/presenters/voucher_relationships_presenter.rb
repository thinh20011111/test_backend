# frozen_string_literal: true

class VoucherRelationshipsPresenter
  attr_reader :saved_voucher, :host_voucher

  def initialize(voucher_ids, current_account_id, **options)
    @voucher_ids = voucher_ids.map { |a| a.is_a?(Voucher) ? a.id : a.to_i }
    @current_account_id = current_account_id

    @saved_voucher = cached[:saved_voucher].merge(Voucher.saved_voucher(@uncached_voucher_ids, @current_account_id))
    @host_voucher = cached[:host_voucher].merge(Voucher.host_voucher(@uncached_voucher_ids, @current_account_id))

    cache_uncached!

    @saved_voucher.merge!(options[:saved_voucher] || {})
    @host_voucher.merge!(options[:host_voucher] || {})
  end

  private

  def cached
    return @cached if defined?(@cached)

    @cached = {
      saved_voucher: {},
      host_voucher: {},
    }

    @uncached_voucher_ids = []

    @voucher_ids.each do |voucher_id|
      maps_for_account = Rails.cache.read("voucher_relationships:#{@current_account_id}:#{voucher_id}")
      if maps_for_account.is_a?(Hash)
        @cached.deep_merge!(maps_for_account)
      else
        @uncached_voucher_ids << voucher_id
      end
    end

    @cached
  end

  def cache_uncached!
    @uncached_voucher_ids.each do |voucher_id|
      maps_for_voucher = {
        saved_voucher: { voucher_id => saved_voucher[voucher_id] },
        host_voucher: { voucher_id => host_voucher[voucher_id] },
      }
      Rails.cache.write("voucher_relationships:#{@current_account_id}:#{voucher_id}", maps_for_voucher, expires_in: 1.day)
    end
  end
end
