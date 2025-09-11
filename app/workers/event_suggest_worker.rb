# frozen_string_literal: true

class EventSuggestWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(event_id)
    event = Event.find(event_id)
    EventSuggestionService.new.call(event)
  end
end
