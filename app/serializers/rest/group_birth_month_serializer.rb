# frozen_string_literal: true

class REST::GroupBirthMonthSerializer < ActiveModel::Serializer
  attributes :month, :count_accounts, :accounts

  def serializable_hash(_a, _b, _options = {})
    @object.map do |month, some_models|
      { month: month, count_accounts: some_models.count, accounts: serialized_items(some_models) }
    end
  end

  private

  def serialized_items(items)
    items.map do |item|
      REST::AccountGroupBirthMonthSerializer.new(item, root: false)
    end
  end
end
