# frozen_string_literal: true

class FetchGroupsService < BaseService
  def call(type, current_account)
    if type == 'featured'
      # # body = $redis.with do |conn|
      # #   conn.get("groups:featuredgroups")
      # # end

      # if body.nil? || !body || body.empty?
      #   @groupIds = Group.where(is_featured: true, is_archived: false, is_private: false, is_visible: true).limit(150).all.pluck(:id)

      #   $redis.with do |conn|
      #     conn.set("groups:featuredgroups", @groupIds.join(","))
      #   end
      #   $redis.with do |conn|
      #     conn.expire("groups:featuredgroups", 6.hours.seconds)
      #   end
      
      @group_ids = Group.includes(:group_accounts).where.not(id: current_account.group_accounts.select(:group_id)).where(is_archived: false, is_private: false, is_visible: true).reorder(created_at: :desc)
      @group_ids
      # else
      #   body.split(",")
      # end
    end
  end
end
