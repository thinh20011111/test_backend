# == Schema Information
#
# Table name: group_rules
#
#  id          :bigint(8)        not null, primary key
#  account_id  :bigint(8)        not null
#  group_id    :bigint(8)        not null
#  title       :string
#  description :text
#  position    :float
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
class GroupRule < ApplicationRecord
  belongs_to :group
  belongs_to :account
end
