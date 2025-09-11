include AccountSync


# include AccountSync

Account.includes(:user).order('users.current_sign_in_at DESC NULLS LAST').limit(1000).all.each do |account|
  account.sync_marketplace
end

pages = Page.where(page_purpose: [:sell_courses, :sell_products]).all
pages.each do |page|
  page.sync_marketplace
end

