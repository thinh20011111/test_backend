# frozen_string_literal: true

class PageUnfavouriteService < BaseService
  include Payloadable

  def call(page_id, status)
    favourite = Favourite.find_by!(page_id: page_id, status: status)
    favourite.destroy!

    Notification.where(activity_id: favourite.id, activity_type: Favourite.class.name).destroy_all
    favourite
  end

end
