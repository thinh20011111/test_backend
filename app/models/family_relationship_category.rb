# == Schema Information
#
# Table name: family_relationship_categories
#
#  id                   :bigint(8)        not null, primary key
#  code                 :string
#  name                 :string
#  reverse_relationship :string
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#
class FamilyRelationshipCategory < ApplicationRecord
end
