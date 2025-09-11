class SyncMediaWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  BATCH_SIZE = 500

  def perform
    MediaAttachment.where.not(status_id: nil, owner_id: nil).where(visibility: nil).in_batches(of: BATCH_SIZE) do |media_batch|
      # Preload status để tránh N+1
      media_batch = media_batch.includes(:status_media)

      media_batch.each do |media|
        status = media.status
        next unless status

        owner_id, owner_type = detect_owner(status)

        media.update_columns(
          visibility: status.visibility,
          post_type: status.post_type,
          owner_id: owner_id,
          owner_type: owner_type,
          post_category_id: status.post_category_id || Status::CATEGORY_UNKNOW
        )
      end
    end
  end

  private

  def detect_owner(status)
    if status.group_id
      [status.group_id, 'Group']
    elsif status.page_id
      [status.page_id, 'Page']
    elsif status.event_id
      [status.event_id, 'Event']
    elsif status.project_id
      [status.project_id, 'Project']
    else
      [status.target_account_id, 'Account']
    end
  end
end
