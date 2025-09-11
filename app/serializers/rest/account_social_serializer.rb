class REST::AccountSocialSerializer < ActiveModel::Serializer
  include RoutingHelper
  attributes :id, :social_category_id, :text

  def id
    object.id.to_s
  end
end
