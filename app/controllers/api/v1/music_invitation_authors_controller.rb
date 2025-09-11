# frozen_string_literal: true

class Api::V1::MusicInvitationAuthorsController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:accounts' }

  def show
    query = current_account.music_invitation_authors
                           .where(status: :pending)
                           .where.not(page_owner_id: current_account.excluded_from_timeline_page_ids)
                           .includes(music: [:media, :banner, page_owner: [:avatar_media]])
    count = query.count
    render json: query.paginate_by_max_id(limit_param(DEFAULT_STATUSES_LIMIT), params[:max_id], params[:since_id], :page_owner_id), adapter: :json,
           each_serializer: REST::Music::MusicInvitationAuthorSerializer, root: 'data', meta: { total: count }
  end
end
