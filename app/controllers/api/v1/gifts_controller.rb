# frozen_string_literal: true

class Api::V1::GiftsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :read }
  before_action :require_user!

  def show
    api_key = '1bnvh9DWFgQ0tjPjZ7Jx95fIypquLD1g'
    url = if params[:q].nil?
            'https://api.giphy.com/v1/gifs/trending'
          else
            'https://api.giphy.com/v1/gifs/search'
          end
    url_trending = 'https://api.giphy.com/v1/gifs/trending'
    parameters = params.permit(:q, :offset, :limit).to_h
    parameters[:api_key] = api_key
    cache_key = "giphy_#{url}_#{parameters.to_param}"
    if url == url_trending
      cached_response = Rails.cache.read(cache_key)
      if cached_response.nil?
        response = HTTP.get(url, params: parameters)
        Rails.cache.write(cache_key, response.parse, expires_in: 1.day)
        render json: response.parse
      else
        render json: cached_response
      end
    else
      response = HTTP.get(url, params: parameters)
      render json: response.parse
    end
  end
end
