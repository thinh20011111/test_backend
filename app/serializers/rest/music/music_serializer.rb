# frozen_string_literal: true

class REST::Music::MusicSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :name, :views_count, :status, :note, :description, :approval_time
  attribute :count, if: :show_count?
  attribute :music_relationship, if: :instance_options?

  # belongs_to :music_category, serializer: REST::Music::MusicCategorySerializer
  # has_many :music_invitation_authors, serializer: REST::Music::AuthorSerializer
  # belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :page_owner, serializer: REST::Lightweight::PageSerializer
  belongs_to :media, serializer: REST::Lightweight::MediaAttachmentSerializer
  belongs_to :banner, serializer: REST::Lightweight::MediaAttachmentSerializer
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :account_approve, serializer: REST::Lightweight::AccountApproveSerializer
  belongs_to :copyright, serializer: REST::Lightweight::MediaAttachmentSerializer
  has_many :authors, serializer: REST::Lightweight::AccountSerializer
  has_many :playlists, serializer: REST::Music::ListPlaylistSerializer
  belongs_to :report_violation, serializer: REST::Lightweight::ReportViolationSerializer
  belongs_to :complain, serializer: REST::Lightweight::ComplainSerializer

  def show_count?
    !instance_options[:total_accounts].nil?
  end

  def count
    instance_options[:total_accounts][object.id]
  end

  def authors
    object.accounts
  end

  def music_relationship
    {
      author_music: !instance_options[:music_relationships].author_music[object.id].nil?,
      invitation_author_music: !instance_options[:music_relationships].invitation_author_music[object.id].nil?,
    }
  end

  def instance_options?
    !instance_options[:music_relationships].nil? && instance_options[:music_relationships].instance_of?(MusicRelationshipsPresenter)
  end
end
