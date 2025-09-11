# frozen_string_literal: true

class REST::Page::PageSettingSerializer < ActiveModel::Serializer
  attributes :updated_at, :visitor_posts, :age_restrictions
end
