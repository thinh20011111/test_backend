# == Schema Information
#
# Table name: frames
#
#  id         :bigint(8)        not null, primary key
#  name       :string           not null
#  url        :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class Frame < ApplicationRecord
  include Paginable
  include PgSearch::Model
  pg_search_scope :search_by_keyword, against: [:name], using: {
    tsearch: { prefix: true },
  }
end
