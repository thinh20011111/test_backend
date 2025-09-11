# frozen_string_literal: true

class ConvertToPageWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  require 'open-uri'
  include RoutingHelper

  def perform(place_id, account_id)
    # abort place_id.inspect
    place = Place.find(place_id)
    account = Account.find(account_id)
    avatar_attachment_id = nil
    avatar_url = place.photos[0]
    if !avatar_url.nil? && avatar_url.instance_of?(String)
      download = URI.open(avatar_url)
      media = MediaAttachment.create!(account: account, file: download)
      avatar_url = full_asset_url(media.file.url(:original))
      media.update(show_url: avatar_url)
      avatar_attachment_id = media.id
    else
      avatar_url = nil
    end
    categories = []

    if place.types
      place.types.each do |type|
        category = PageCategory.where(text: type).first_or_create
        categories << category
      end
    end

    # point = RGeo::Geographic.spherical_factory(srid: 4326).parse_wkt(place.location.to_s)
    # location = {
    #   'lat': point.latitude,
    #   'lng': point.longitude,
    # }
    page = Page.where(place_id: place.place_id).first

    if page.nil?
      Page.create!({
                     title: place.name,
        rating: place.rating,
        review_count: place.user_ratings_total,
        place_id: place.place_id,
        phone_number: place.phone,
        website: place.website,
        last_status_at: Time.now.utc,
        zip: place.postal_code,
        address: place.formatted_address,
        country_code: place.country_code,
        rank: place.rank,
        location: place.location,
        total_score: place.total_score,
        state: place.state,
        city: place.city,
        street: place.street,
        avatar_url: avatar_url,
        avatar_attachment_id: avatar_attachment_id,
        page_categories: categories,
                   })
      # abort a.inspect
    end
  end
end
