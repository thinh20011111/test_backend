# frozen_string_literal: true

class UpdateProductWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options queue: 'marketplace_pull'

  def perform(page_id)
  end
end
