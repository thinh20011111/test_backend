# == Schema Information
#
# Table name: provinces
#
#  id             :bigint(8)        not null, primary key
#  __gid          :integer
#  name           :string
#  code           :string
#  province_id    :integer
#  province_name  :string
#  country_id     :integer
#  province_code  :integer
#  name_extension :string
#  is_enable      :integer
#  region_id      :integer
#  region_cpn     :integer
#  can_update_cod :boolean
#  status         :integer
#  created_at     :datetime
#  updated_at     :datetime
#  geometry       :jsonb
#  center_point   :jsonb
#
class Province < ApplicationRecord
  has_many :pages
  include Paginable
  include PgSearch::Model
  pg_search_scope :search_by_title, against: :province_name, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  include Cacheable
  validates :province_id, uniqueness: true, presence: true
end
