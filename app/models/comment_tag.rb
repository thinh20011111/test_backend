# == Schema Information
#
# Table name: comment_tags
#
#  id              :bigint(8)        not null, primary key
#  comment_id      :bigint(8)        not null
#  account_id      :bigint(8)        not null
#  entity_id       :bigint(8)
#  entity_type     :string
#  mentions_status :string           default("pending")
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#
class CommentTag < ApplicationRecord
  enum mentions_status: {
    pending: 'pending',
    rejected: 'rejected',
    approved: 'approved',
  }

  belongs_to :entity, polymorphic: true
  belongs_to :comment
end
