# == Schema Information
#
# Table name: districts
#
#  id             :bigint(8)        not null, primary key
#  district_id    :integer          not null
#  province_id    :integer          not null
#  district_name  :string           not null
#  code           :integer
#  data_type      :integer
#  name_extension :string           default([]), is an Array
#  is_enable      :integer
#  support_type   :integer
#  can_update_cod :boolean
#  status         :integer
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#
class District < ApplicationRecord
  include Paginable
  include PgSearch::Model
  pg_search_scope :search_by_title, against: :district_name, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  include Cacheable
  validates :district_id, uniqueness: true, presence: true
end
