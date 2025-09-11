# frozen_string_literal: true

class REST::Lightweight::FavouriteSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :custom_vote_type

end
