# == Schema Information
#
# Table name: status_backgrounds
#
#  id            :bigint(8)        not null, primary key
#  name          :string           not null
#  url           :string
#  style         :jsonb
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  category_name :string
#
class StatusBackground < ApplicationRecord
    has_many :statuses, class_name: 'Status'
end
