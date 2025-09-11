# frozen_string_literal: true

class ProcessHashtagsService < BaseService
  def call(status, tags = [])
    tags    = Extractor.extract_hashtags(status.text) if status.local?
    records = []

    Tag.find_or_create_by_names(tags, {momentable: status.post_type == 'moment'}) do |tag|
      records << tag
      tag.update(last_status_at: status.created_at) if tag.last_status_at.nil? || (tag.last_status_at < status.created_at && tag.last_status_at < 12.hours.ago)
    end
    records_to_insert = records.map { |tag| { status_id: status.id, tag_id: tag.id } }
    StatusesTag.insert_all(records_to_insert, unique_by: [:tag_id, :status_id]) if records_to_insert.present?
    return unless status.distributable?

    status.account.featured_tags.where(tag_id: records.map(&:id)).each do |featured_tag|
      featured_tag.increment(status.created_at)
    end
  end
end
