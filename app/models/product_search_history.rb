# == Schema Information
#
# Table name: product_search_histories
#
#  id            :bigint(8)        not null, primary key
#  account_id    :bigint(8)        not null
#  search_params :string
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
class ProductSearchHistory < ApplicationRecord
  belongs_to :account
end
