# == Schema Information
#
# Table name: statuses_tags
#
#  status_id :bigint(8)        not null
#  tag_id    :bigint(8)        not null
#
class StatusesTag < ApplicationRecord
  belongs_to :status
  belongs_to :tag
end
