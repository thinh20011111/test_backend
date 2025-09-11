# == Schema Information
#
# Table name: request_change_title_pages
#
#  id                 :bigint(8)        not null, primary key
#  page_id            :bigint(8)
#  new_title          :string
#  note_admin         :string
#  account_id         :bigint(8)
#  account_approve_id :bigint(8)
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#
class RequestChangeTitlePage < ApplicationRecord
    belongs_to :account_approve, class_name: 'Account', foreign_key: 'account_approve_id', optional: true
    belongs_to :account
    belongs_to :page
end
