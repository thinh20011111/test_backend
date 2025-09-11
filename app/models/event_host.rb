# == Schema Information
#
# Table name: event_hosts
#
#  id            :bigint(8)        not null, primary key
#  event_id      :bigint(8)        not null
#  account_id    :bigint(8)        not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  page_owner_id :bigint(8)
#
class EventHost < ApplicationRecord
  include Paginable
  after_save :remove_relationship
  belongs_to :account
  belongs_to :event
  belongs_to :page_owner, class_name: 'Page', foreign_key: 'page_owner_id', optional: true

  def remove_relationship
    Rails.cache.delete_matched("event_relationship:#{account_id}:#{event_id}")
  rescue => e
    Rails.logger.error "Cache deletion failed for event_relationship:#{account_id}:#{event_id} - Error: #{e.message}"
  end
end
