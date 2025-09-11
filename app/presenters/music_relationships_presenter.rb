# frozen_string_literal: true

class MusicRelationshipsPresenter
  attr_reader :author_music, :invitation_author_music

  def initialize(music_ids, current_account_id, **options)
    @music_ids = music_ids.map { |a| a.is_a?(Music) ? a.id : a.to_i }
    @current_account_id = current_account_id

    @author_music = cached[:author_music].merge(Music.author_music(@uncached_music_ids, @current_account_id))
    @invitation_author_music = cached[:invitation_author_music].merge(Music.invitation_author_music(@uncached_music_ids, @current_account_id))

    cache_uncached!

    @author_music.merge!(options[:author_music] || {})
    @invitation_author_music.merge!(options[:invitation_author_music] || {})
  end

  private

  def cached
    return @cached if defined?(@cached)

    @cached = {
      author_music: {},
      invitation_author_music: {},
    }

    @uncached_music_ids = []

    @music_ids.each do |music_id|
      maps_for_account = Rails.cache.read("music_relationship:#{@current_account_id}:#{music_id}")
      if maps_for_account.is_a?(Hash)
        @cached.deep_merge!(maps_for_account)
      else
        @uncached_music_ids << music_id
      end
    end

    @cached
  end

  def cache_uncached!
    @uncached_music_ids.each do |music_id|
      maps_for_music = {
        author_music: { music_id => author_music[music_id] },
        invitation_author_music: { music_id => invitation_author_music[music_id] },
      }
      Rails.cache.write("music_relationship:#{@current_account_id}:#{music_id}", maps_for_music, expires_in: 1.day)
    end
  end
end
