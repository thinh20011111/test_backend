# == Schema Information
#
# Table name: account_display_fields
#
#  id                             :bigint(8)        not null, primary key
#  field                          :string
#  account_general_information_id :bigint(8)
#  visibility                     :integer
#
class AccountDisplayField < ApplicationRecord
  enum visibility: [:public, :friend, :private], _suffix: :visibility
  belongs_to :account_general_information
end
