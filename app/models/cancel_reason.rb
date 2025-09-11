# == Schema Information
#
# Table name: cancel_reasons
#
#  id          :bigint(8)        not null, primary key
#  text        :string           not null
#  cancel_type :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
class CancelReason < ApplicationRecord
  enum cancel_type: {
    buyer: 'buyer',
    seller: 'seller',
  }
end
