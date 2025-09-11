# frozen_string_literal: true

class REST::Lightweight::StatusMediaSerializer < ActiveModel::Serializer
  attributes :id, :favourites_count, :reblogs_count, :replies_total, :post_type, :reactions, :view_3s

  def id
    object.id.to_s
  end

  attribute :viewer_reaction, if: :current_user?

  def current_user?
    defined?(current_user) && !current_user.nil?
  end

  def viewer_reaction
    if instance_options && instance_options[:status_relationships]
      instance_options[:status_relationships].reactions_map[object.id] || nil
    else
      current_user.account.viewer_reaction?(object)
    end
  end
end
