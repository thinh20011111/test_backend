Transaction.where(source_transaction: :donate, entity_type: 'Status').where.not(page_id: nil).update_all(source_transaction: :donate_page)
Transaction.where(source_transaction: :donate, entity_type: 'Music').where.not(page_id: nil).update_all(source_transaction: :donate_music)
Transaction.where(detail_type: 'donate_project').update_all(source_transaction: :donate_project)
Transaction.where(detail_type: 'invest_project').update_all(source_transaction: :invest_project)
Transaction.where(detail_type: 'payment_course').update_all(source_transaction: :payment_course)
Transaction.where(detail_type: 'payment_order').update_all(source_transaction: :payment_order)
Transaction.where(entity_type: 'Status', page_id: nil).find_each do |transaction|
  if transaction.entity_id.present?
    source_transaction = Status.find(transaction.entity_id)&.in_reply_to_id.nil? ? :donate_post : :donate_comment
    transaction.update_columns(source_transaction: source_transaction)
  end
end
