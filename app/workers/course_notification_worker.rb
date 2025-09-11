class CourseNotificationWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  sidekiq_options queue: 'marketplace_default'
  def perform(course_id, account_id, status_id)
  end
end
