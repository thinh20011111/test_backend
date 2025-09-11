# == Schema Information
#
# Table name: relationship_categories
#
#  id          :bigint(8)        not null, primary key
#  code        :string
#  name        :string
#  has_partner :boolean          default(FALSE)
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
class RelationshipCategory < ApplicationRecord
end
