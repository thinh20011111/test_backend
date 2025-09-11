
Page.where(is_place: [false, nil]).where.not(account_id: nil).select(:id, :account_id).find_each do |page|
  page_account = PageAccount.find_by(page_id: page.id, account_id: page.account_id)
  page_account.update(role: :owner) if page_account.present?
  page_invitation = PageInvitation.find_or_initialize_by(page_id: page.id, target_account_id: page.account_id, status: 'Approved')
  page_invitation.update(role: 'owner', account_id: page.account_id)
end
