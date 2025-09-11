# == Schema Information
#
# Table name: status_activities
#
#  id         :bigint(8)        not null, primary key
#  name       :string           not null
#  url        :string
#  parent_id  :bigint(8)
#  data_type  :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class StatusActivity < ApplicationRecord
  include PgSearch::Model
  include AccountSync
  pg_search_scope :search_by_name, against: :name, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }

  has_many :statuses, class_name: 'Status'
  belongs_to :parent, foreign_key: 'parent_id', class_name: 'StatusActivity', optional: true
end
