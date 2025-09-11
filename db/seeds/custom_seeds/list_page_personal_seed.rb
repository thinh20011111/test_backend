Page.joins(:account)
    .where(page_type: 'personal', account: {identity_verification: true})
    .update_all(identity_verification: true)
