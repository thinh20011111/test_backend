# == Schema Information
#
# Table name: admin_menus
#
#  id   :bigint(8)        not null, primary key
#  name :string
#  code :string
#
module Admin
  class AdminMenu < ApplicationRecord
    self.table_name = 'admin_menus'

    MODULE_HR_CODE = 'quan-ly-nhan-su'

    has_many :user_menus, class_name: 'Admin::UserMenu'
    has_many :users, through: :user_menus
  end
end
