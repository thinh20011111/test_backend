# frozen_string_literal: true

class  REST::Recruit::RecruitCategoriesSerializer < ActiveModel::Serializer
  attributes :id, :text, :icon

  def id
    object.id.to_s
  end
end
