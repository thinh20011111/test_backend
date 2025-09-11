# frozen_string_literal: true

class REST::RequestGroupSerializer < ActiveModel::Serializer
    belongs_to :group, serializer: REST::GroupSerializer
end