# frozen_string_literal: true

module PageInteractions
  extend ActiveSupport::Concern

  class_methods do
    def following_page(page_ids, account_id)
      follow_mapping(PageFollow.where(page_id: page_ids, account: account_id), :page_id)
    end

    def like_page(page_ids, account_id)
      follow_mapping(PageLike.where(page_id: page_ids, account: account_id), :page_id)
    end

    def owner_page(page_ids, account_id)
      follow_mapping(PageAccount.where(page_id: page_ids, account: account_id, role: :owner), :page_id)
    end

    def admin_page(page_ids, account_id)
      follow_mapping(PageAccount.where(page_id: page_ids, account: account_id, role: :admin), :page_id)
    end

    def moderator_page(page_ids, account_id)
      follow_mapping(PageAccount.where(page_id: page_ids, account: account_id, role: :moderator), :page_id)
    end

    def editor_page(page_ids, account_id)
      follow_mapping(PageAccount.where(page_id: page_ids, account: account_id, role: :editor), :page_id)
    end

    def block_page(page_ids, account_id)
      follow_mapping(BlockPage.where(page_id: page_ids, account: account_id), :page_id)
    end

    def page_block(page_ids, account_id)
      follow_mapping(PageBlock.where(page_id: page_ids, account: account_id), :page_id)
    end

    private

    def follow_mapping(query, field)
      query.pluck(field).index_with(true)
    end
  end
end
