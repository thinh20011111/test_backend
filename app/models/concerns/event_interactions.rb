# frozen_string_literal: true

module EventInteractions
  extend ActiveSupport::Concern

  class_methods do
    def going_event(event_ids, account_id)
      follow_mapping(EventAccount.where(event_id: event_ids, account: account_id, status: :going), :event_id)
    end

    def interested_event(event_ids, account_id)
      follow_mapping(EventAccount.where(event_id: event_ids, account: account_id, status: :interested), :event_id)
    end

    def maybe_event(event_ids, account_id)
      follow_mapping(EventAccount.where(event_id: event_ids, account: account_id, status: :maybe), :event_id)
    end

    def host_event(event_ids, account_id)
      follow_mapping(EventHost.where(event_id: event_ids, account: account_id), :event_id)
    end

    def invitation_host_event(event_ids, account_id)
      follow_mapping(EventInvitationHost.where(event_id: event_ids, target_account_id: account_id, status: :pending), :event_id)
    end

    def invitation_event(event_ids, account_id)
      follow_mapping(EventInvitation.where(event_id: event_ids, target_account_id: account_id, status: :pending), :event_id)
    end

    private

    def follow_mapping(query, field)
      query.pluck(field).index_with(true)
    end
  end
end
