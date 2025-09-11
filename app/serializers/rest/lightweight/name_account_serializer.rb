# frozen_string_literal: true

class REST::Lightweight::NameAccountSerializer < ActiveModel::Serializer

  attributes :id, :username, :display_name
 
  def id
    object.id.to_s
  end

  def display_name
    object.display_name
  end
end
