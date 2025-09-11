# frozen_string_literal: true

class PageUnfavouriteWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(page_id, status_id)
    PageUnfavouriteService.new.call(page_id, Status.find(status_id))
  rescue ActiveRecord::RecordNotFound
    true
  end
end
