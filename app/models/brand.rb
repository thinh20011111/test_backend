# == Schema Information
#
# Table name: brands
#
#  id           :bigint(8)        not null, primary key
#  name         :string           not null
#  icon         :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  reference_id :bigint(8)
#
class Brand < ApplicationRecord
  include Cacheable
  include Paginable
  include PgSearch::Model
  pg_search_scope :search_by_title, against: :name, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
end
