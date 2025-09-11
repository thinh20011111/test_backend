# == Schema Information
#
# Table name: account_general_informations
#
#  id            :bigint(8)        not null, primary key
#  account_id    :bigint(8)        not null
#  description   :text
#  address       :text
#  gender        :integer
#  birth_date    :integer
#  birth_month   :integer
#  birth_year    :integer
#  other_name    :string
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  phone_number  :string
#  place_live_id :bigint(8)
#  hometown_id   :bigint(8)
#
class AccountGeneralInformation < ApplicationRecord
  include Cacheable
  
  NUMBER_REGEX = /\d[0-9]\)*\z/
  enum gender: [:male, :female, :other], _suffix: :gender
  validates :phone_number, uniqueness: true, allow_blank: true
  validates :phone_number, format: { with: NUMBER_REGEX, allow_blank: true }, length: { is: 10, allow_blank: true }, if: -> { will_save_change_to_phone_number?}
  validates :other_name, length: { maximum: 20, allow_blank: true, message: 'Không vượt quá 20 ký tự' }
  validates :description, length: { maximum: 100, allow_blank: true, message: 'Không vượt quá 100 ký tự' }
  belongs_to :account
  belongs_to :place_live, class_name: 'Page', optional: true
  belongs_to :hometown, class_name: 'Page', optional: true
  has_many :account_display_fields
  has_many :account_social
  has_many :account_web_link

end
