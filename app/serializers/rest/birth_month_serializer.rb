# frozen_string_literal: true

class REST::BirthMonthSerializer < ActiveModel::Serializer
  attributes :count_accounts, :accounts


  def serializable_hash(_a, _b, _options = {})
    { count_accounts: @object.count, accounts: serialized_items(@object) }
  end

  private

  def serialized_items(items)
    items.map do |item|
      REST::AccountBirthMonthSerializer.new(item, root: false, account_relationships: instance_options[:account_relationships])
    end
  end

end
