# frozen_string_literal: true

class REST::Marketplace::VoucherSerializer < ActiveModel::Serializer
  attributes :id, :account_id, :title, :code, :start_time, :end_time, :display_voucher_early, :start_save_time, :voucher_type, :used_count,
             :reward_type, :discount_type, :amount, :maximum_discount_price, :minimum_basket_price, :usage_quantity, :max_distribution_per_buyer,
             :display_setting, :applicable_products, :product_ids, :created_at, :updated_at

  attribute :voucher_relationships, if: :instance_options?
  belongs_to :page, serializer: REST::Lightweight::PageSerializer

  def id
    object.id.to_s
  end

  def account_id
    object.account_id.to_s
  end

  def voucher_relationships
    {
      saved_voucher: !instance_options[:voucher_relationships].saved_voucher[object.id].nil?,
      host_voucher: !instance_options[:voucher_relationships].host_voucher[object.id].nil?,
    }
  end

  def instance_options?
    !instance_options[:voucher_relationships].nil? && instance_options[:voucher_relationships].instance_of?(VoucherRelationshipsPresenter)
  end
end
