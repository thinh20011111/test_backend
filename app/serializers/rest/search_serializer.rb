# frozen_string_literal: true

class REST::SearchSerializer < ActiveModel::Serializer
  has_many :accounts, serializer: REST::Lightweight::AccountSerializer, if: :with_accounts?
  has_many :statuses, serializer: REST::StatusSerializer, if: :with_statuses?
  has_many :hashtags, serializer: REST::TagSerializer, if: :with_hashtags?
  has_many :groups, serializer: REST::Lightweight::GroupSerializer, if: :with_groups?
  has_many :pages, serializer: REST::Lightweight::PageSerializer, if: :with_pages?
  has_many :musics, serializer: REST::Lightweight::MusicSerializer, if: :with_musics?
  has_many :playlists, serializer: REST::Lightweight::PlaylistSerializer, if: :with_playlists?

  def with_accounts?
    instance_options[:type].nil? || instance_options[:type].include?('accounts')
  end

  def with_statuses?
    instance_options[:type].nil? || instance_options[:type].include?('statuses')
  end

  def with_hashtags?
    instance_options[:type].nil? || instance_options[:type].include?('hashtags')
  end

  def with_groups?
    instance_options[:type].nil? || instance_options[:type].include?('groups')
  end

  def with_pages?
    instance_options[:type].nil? || instance_options[:type].include?('pages')
  end

  def with_musics?
    instance_options[:type].nil? || instance_options[:type].include?('musics')
  end

  def with_playlists?
    instance_options[:type].nil? || instance_options[:type].include?('playlists')
  end
end
