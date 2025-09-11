# frozen_string_literal: true

module MusicInteractions
  extend ActiveSupport::Concern

  class_methods do

    def author_music(music_ids, account_id)
      follow_mapping(MusicAuthor.where(music_id: music_ids, account_id: account_id), :music_id)
    end

    def invitation_author_music(music_ids, account_id)
      follow_mapping(MusicInvitationAuthor.where(music_id: music_ids, target_account_id: account_id), :music_id)
    end

    private

    def follow_mapping(query, field)
      query.pluck(field).index_with(true)
    end
  end
end
