# frozen_string_literal: true

class REST::Marketplace::ItemShoppingCartSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :page_id, :items

  def serializable_hash(_a, _b, _options = {})
    @object.map do |page_id, some_models|
      { page_id: page_id.to_s,
        title: serialized_page(some_models)[0].attributes[:title],
        avatar_id: serialized_page(some_models)[0].attributes[:avatar_id].to_s,
        username: serialized_page(some_models)[0].attributes[:username],
        items: serialized_items(some_models) }
    end
  end

  private

  def serialized_items(items)
    items.map do |item|
      REST::Marketplace::ItemSerializer.new(item, root: false)
    end
  end

  def serialized_page(items)
    items.map do |item|
      REST::Product::PageSerializer.new(item, root: false)
    end
  end
end