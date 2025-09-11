# frozen_string_literal: true

class SeriesRelationshipsPresenter
  attr_reader :follow_series

  def initialize(series_ids, current_account_id, **options)
    @series_ids = series_ids.map { |a| a.is_a?(Course) ? a.id : a.to_i }
    @current_account_id = current_account_id

    @follow_series = cached[:follow_series].merge(Series.follow_series(@uncached_series_ids, @current_account_id))

    cache_uncached!

    @follow_series.merge!(options[:follow_series] || {})
  end

  private

  def cached
    return @cached if defined?(@cached)

    @cached = {
      follow_series: {},
    }

    @uncached_series_ids = []

    @series_ids.each do |series_id|
      maps_for_account = Rails.cache.read("series_relationships:#{@current_account_id}:#{series_id}")
      if maps_for_account.is_a?(Hash)
        @cached.deep_merge!(maps_for_account)
      else
        @uncached_series_ids << series_id
      end
    end

    @cached
  end

  def cache_uncached!
    @uncached_series_ids.each do |series_id|
      maps_for_series = {
        follow_series: { series_id => follow_series[series_id] },
      }
      Rails.cache.write("series_relationships:#{@current_account_id}:#{series_id}", maps_for_series, expires_in: 1.day)
    end
  end
end
