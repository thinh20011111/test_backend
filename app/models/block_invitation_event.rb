# == Schema Information
#
# Table name: block_invitation_events
#
#  id                :bigint(8)        not null, primary key
#  target_account_id :bigint(8)        not null
#  account_id        :bigint(8)        not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
class BlockInvitationEvent < ApplicationRecord
  include Paginable

  belongs_to :account
  belongs_to :target_account, class_name: 'Account'
end
