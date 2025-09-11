# == Schema Information
#
# Table name: group_types
#
#  id          :bigint(8)        not null, primary key
#  name        :string           default(""), not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  description :string
#  icon        :string
#
class GroupType < ApplicationRecord
end
