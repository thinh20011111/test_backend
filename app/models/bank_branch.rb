# == Schema Information
#
# Table name: bank_branches
#
#  id             :bigint(8)        not null, primary key
#  bank_id        :bigint(8)
#  reference_id   :integer
#  bank_region_id :integer
#  branch_name    :string           not null
#  code           :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#
class BankBranch < ApplicationRecord
  include Paginable
  include PgSearch::Model
  pg_search_scope :search_by_title, against: :branch_name, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  include Cacheable
  belongs_to :bank, optional: true

end
