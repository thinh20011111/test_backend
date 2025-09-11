include AccountSync
include RoutingHelper
Page.where(place_id: nil).where.not(account_id: nil).all.each do |page|
  page.sync_page_chat
end