# frozen_string_literal: true

class ProductRelationshipsPresenter
  attr_reader :follow_product, :host_product

  def initialize(product_ids, current_account_id, **options)
    @product_ids = product_ids.map { |a| a.is_a?(Product) ? a.id : a.to_i }
    @current_account_id = current_account_id

    @follow_product = cached[:follow_product].merge(Product.follow_product(@uncached_product_ids, @current_account_id))
    @host_product = cached[:host_product].merge(Product.host_product(@uncached_product_ids, @current_account_id))

    cache_uncached!

    @follow_product.merge!(options[:follow_product] || {})
    @host_product.merge!(options[:host_product] || {})
  end

  private

  def cached
    return @cached if defined?(@cached)

    @cached = {
      follow_product: {},
      host_product: {},
    }

    @uncached_product_ids = []

    @product_ids.each do |product_id|
      maps_for_account = Rails.cache.read("product_relationships:#{@current_account_id}:#{product_id}")
      if maps_for_account.is_a?(Hash)
        @cached.deep_merge!(maps_for_account)
      else
        @uncached_product_ids << product_id
      end
    end

    @cached
  end

  def cache_uncached!
    @uncached_product_ids.each do |product_id|
      maps_for_product = {
        follow_product: { product_id => follow_product[product_id] },
        host_product: { product_id => host_product[product_id] },
      }
      Rails.cache.write("product_relationships:#{@current_account_id}:#{product_id}", maps_for_product, expires_in: 1.day)
    end
  end
end
