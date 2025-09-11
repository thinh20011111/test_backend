class REST::AccountWebLinkSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :url

  def id
    object.id.to_s
  end
end
