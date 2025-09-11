# frozen_string_literal: true

class Api::V1::Musics::MusicInvitationAuthorsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }

  before_action :require_user!
  before_action :set_music

  def invitations_respond
    ApplicationRecord.transaction do
      if params[:status] == 'rejected'
        MusicInvitationAuthor.where(music: @music, target_account: current_account, status: :pending).update(status: params[:status])
        render json: { message: 'ok', status: params[:status] }
      elsif params[:status] == 'approved'
        @music_account = MusicAuthor.where(music: @music, account: current_account).first
        @music_invitation = MusicInvitationAuthor.find_by!(music: @music, target_account: current_account)
        if @music_account.nil?
          @music_account = MusicAuthor.where(music: @music, account: current_account).first_or_create!
        end
        MusicInvitationAuthor.where(music: @music, target_account: current_account, status: :pending).update_all(status: 'approved')
        # LocalNotificationWorker.perform_async(@music_invitation.account_id, @music_invitation.id, @music_invitation.class.name, :accept_music_invitation_author)
        LocalNotificationProducer.call({ receiver_account_id: @music_invitation.account_id, activity_id: @music_invitation.id, activity_class_name: @music_invitation.class.name, type: :accept_music_invitation_author })
        render json: { message: 'ok', status: params[:status] }
      else
        render json: { message: 'error', status: params[:status] }
      end
    end
  end

  def show
    @invitation = load_music_invitation_authors.paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :account_id
    )

    render json: @invitation, each_serializer: REST::Music::MusicInvitationAuthorSerializer, root: 'data', meta: { total: load_music_invitation_authors.count }
  end

  private

  def set_music
    @music = Music.find(params[:music_id])
  end

  def load_music_invitation_authors
    scope = @music.music_invitation_authors.includes([:target_account]).reorder(:id)
    scope = scope.where(status: params[:status]) if params[:status]
    scope
  end
end
