# == Schema Information
#
# Table name: user_menus
#
#  id            :bigint(8)        not null, primary key
#  user_id       :integer
#  admin_menu_id :integer
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
class Admin::UserMenu < ApplicationRecord
  self.table_name = 'user_menus'

  belongs_to :user
  belongs_to :admin_menu
end
