# frozen_string_literal: true

class Api::V1::GroupInvitationsController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:accounts' }

  def show
    @group_invitations = load_groups(params[:role]).reorder(:group_id)
    @group_invitations = cache_collection_paginated_by_id( @group_invitations,
      GroupInvitation,
      limit_param(DEFAULT_STATUSES_LIMIT),
      params_slice(:max_id, :since_id, :min_id, :offset))
    
    render json: @group_invitations, adapter: :json, each_serializer: REST::GroupInvitationSerializer,
           root: 'data', meta: { total: load_groups(params[:role]).count }
  end

  private

  def load_groups(role)
    query = current_account.group_invitations.where(status: :pending)
                           .joins([:account, :target_account, :group])
                           .where.not(groups: { status: 'locked' })
    if role.nil?
      query
    elsif role == 'admin'
      query.merge(GroupInvitation.where(role: ['admin', 'moderator']))
    elsif role == 'member'
      query.merge(GroupInvitation.where(role: 'member'))
    end
  end
end
