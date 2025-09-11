# frozen_string_literal: true

class REST::SeriesFollowSerializer < ActiveModel::Serializer

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :series, serializer: REST::SeriesSerializer

end
