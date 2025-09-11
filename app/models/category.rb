# == Schema Information
#
# Table name: categories
#
#  id            :bigint(8)        not null, primary key
#  text          :string           not null
#  code          :string
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  icon          :string
#  category_type :string
#
class Category < ApplicationRecord
  has_many :projects
  include Cacheable
  include PgSearch::Model
  include Paginable
  pg_search_scope :search_by_title, against: :text, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
end
