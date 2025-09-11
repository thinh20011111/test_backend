# == Schema Information
#
# Table name: account_post_categories
#
#  id               :bigint(8)        not null, primary key
#  category_id      :bigint(8)
#  post_category_id :bigint(8)
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
class AccountPostCategory < ApplicationRecord
end
