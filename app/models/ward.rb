# == Schema Information
#
# Table name: wards
#
#  id             :bigint(8)        not null, primary key
#  ward_code      :string           not null
#  district_id    :integer          not null
#  ward_name      :string           not null
#  name_extension :string           default([]), is an Array
#  support_type   :integer
#  deliver_type   :integer
#  can_update_cod :boolean
#  status         :integer
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#
class Ward < ApplicationRecord
  include Paginable
  include PgSearch::Model
  pg_search_scope :search_by_title, against: :ward_name, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  include Cacheable
  validates :ward_code, uniqueness: true, presence: true
end
