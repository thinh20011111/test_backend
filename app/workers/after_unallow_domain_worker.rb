# frozen_string_literal: true

class AfterUnallowDomainWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(domain)
    AfterUnallowDomainService.new.call(domain)
  end
end
