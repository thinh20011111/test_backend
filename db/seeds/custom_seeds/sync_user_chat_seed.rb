include AccountSync
Account.includes(:user).order('users.current_sign_in_at DESC NULLS LAST').where(id: 107847827158179141).limit(1000).all.each do |account|
  account.update_user
end