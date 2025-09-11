# frozen_string_literal: true

class Api::V1::PageInvitationsController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:accounts' }

  def show
    @invitations = load_invitations.reorder(:page_id)
    @invitations = cache_collection_paginated_by_id(
      load_invitations,
      PageInvitation,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id, :offset)
    )
    render json: @invitations, adapter: :json, each_serializer: REST::Page::PageInvitationSerializer,
           root: 'data', meta: { total: load_invitations.count }
  end

  private

  def load_invitations
    current_account.page_invitations.where(status: :pending).joins(:account, :target_account, :page)
  end
end
