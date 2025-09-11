# == Schema Information
#
# Table name: banks
#
#  id            :bigint(8)        not null, primary key
#  bank_name     :string           not null
#  valid_lengths :integer          default([]), is an Array
#  reference_id  :bigint(8)
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
class Bank < ApplicationRecord
  include Paginable
  include PgSearch::Model
  pg_search_scope :search_by_title, against: :bank_name, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  include Cacheable
  has_many :bank_branches, dependent: :destroy

end
