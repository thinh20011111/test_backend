# frozen_string_literal: true

class Scheduler::MediaCleanupScheduler
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options retry: 0

  def perform
    unattached_media.find_each(&:destroy)
  end

  private

  def unattached_media
    MediaAttachment.reorder(nil).unattached.where('created_at < ?', 1.day.ago).where(attachment_linked: false)
  end
end
