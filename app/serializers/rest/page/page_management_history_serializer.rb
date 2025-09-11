# frozen_string_literal: true

class REST::Page::PageManagementHistorySerializer < ActiveModel::Serializer
  include RoutingHelper
  attributes :id, :activity_type, :includes, :created_at, :description
  def includes
    account = object.account
    res = [{ type: :account, id: account.id.to_s, title: account.display_name, avatar: avatar(account)}]
    if object.target_account_id
      target_account = object.target_account
      res.push({ type: :target_account, id: target_account.id.to_s, title: target_account.display_name, avatar: avatar(target_account) })
    end
    res
  end

  def avatar(account)
    account.link_avatar_url
  end

  # def avatar_static(account)
  #   full_asset_url(account.suspended? ? account.avatar.default_url : account.avatar_static_url)
  # end
end
