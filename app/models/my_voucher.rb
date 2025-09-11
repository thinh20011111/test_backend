# == Schema Information
#
# Table name: my_vouchers
#
#  id         :bigint(8)        not null, primary key
#  account_id :bigint(8)        not null
#  voucher_id :bigint(8)        not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class MyVoucher < ApplicationRecord
  include Paginable
  include PgSearch::Model
  pg_search_scope :search_by_title, against: :code, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  include Cacheable
  belongs_to :account
  belongs_to :voucher
  after_commit :remove_relationship

  def remove_relationship
    Rails.cache.delete_matched("voucher_relationships:#{account_id}:#{voucher_id}")
  end
end
