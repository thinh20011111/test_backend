class REST::SocialCategorySerializer < ActiveModel::Serializer
  include RoutingHelper
  attributes :id, :name, :icon, :url
end
