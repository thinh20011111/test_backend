# frozen_string_literal: true

class REST::FeedbackCategorySerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :text

end
