# frozen_string_literal: true

class REST::Notification::CommentSerializer < ActiveModel::Serializer
  attributes :id, :created_at, :status_id, :page_owner_id,
             :sensitive, :reactions, :in_reply_to_id, :content,
             :favourites_count, :reactions, :replies_count

  attribute :viewer_reaction, if: :current_user?
  attribute :text
  attribute :card
  attribute :uuid

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer

  belongs_to :page_owner, serializer: REST::Lightweight::LitePageSerializer
  belongs_to :thread, serializer: REST::Notification::CommentThreadSerializer, if: :thread?

  belongs_to :status, serializer: REST::Notification::ThreadSerializer

  has_many :comment_tags, key: :status_tags, serializer: REST::CommentTagSerializer

  def thread?
    object.in_reply_to_id.present?
  end

  def id
    object.id.to_s
  end

  def status_id
    object.status_id.to_s
  end

  def card
    extrabody = if object.extra_body.instance_of?(String)
                  JSON.parse(object.extra_body).presence
                else
                  object.extra_body.presence
                end
    if extrabody && (extrabody['url']&.include?('giphy.gif') || extrabody['link']&.include?('giphy.gif'))
      extrabody['provider_name'] = :GIPHY
    end
    extrabody
  end

  def in_reply_to_id
    object.in_reply_to_id&.to_s
  end

  def in_reply_to_account_id
    object.in_reply_to_account_id&.to_s
  end

  def current_user?
    !current_user.nil?
  end

  def sensitive
    if current_user? && current_user.account_id == object.account_id
      object.sensitive
    else
      object.account.sensitized? || object.sensitive
    end
  end

  def viewer_reaction
    if instance_options && instance_options[:comment_relationships]
      instance_options[:comment_relationships].reactions_map[object.id] || nil
    else
      current_user.account.viewer_reaction_comment?(object)
    end
  end

  def extra_body
    if object.extra_body.instance_of?(String)
      JSON.parse(object.extra_body).presence
    else
      object.extra_body.presence
    end
  end

  def uuid
    instance_options[:uuid] || id.to_s
  end
end
