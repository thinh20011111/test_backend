# frozen_string_literal: true

module SeriesInteractions
  extend ActiveSupport::Concern

  class_methods do

    def follow_series(series_ids, account_id)
      follow_mapping(SeriesFollow.where(series_id: series_ids, account: account_id), :series_id)
    end

    private

    def follow_mapping(query, field)
      query.pluck(field).index_with(true)
    end
  end
end
