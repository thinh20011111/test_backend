# frozen_string_literal: true

module RecruitInteractions
  extend ActiveSupport::Concern

  class_methods do

    def follow_recruit(recruit_ids, account_id)
      follow_mapping(RecruitFollower.where(recruit_id: recruit_ids, account: account_id), :recruit_id)
    end

    def host_recruit(recruit_ids, account_id)
      follow_mapping(Recruit.where(id: recruit_ids, account: account_id), :id)
    end

    def invitation_follow_recruit(recruit_ids, account_id)
      follow_mapping(RecruitInvitation.where(recruit_id: recruit_ids, target_account_id: account_id, status: :pending), :recruit_id)
    end

    def apply_pending(recruit_ids, account_id)
      follow_mapping(RecruitApply.where(recruit_id: recruit_ids, account: account_id, status: :pending), :recruit_id)
    end

    def apply_approved(recruit_ids, account_id)
      follow_mapping(RecruitApply.where(recruit_id: recruit_ids, account: account_id, status: :approved), :recruit_id)
    end

    def apply_rejected(recruit_ids, account_id)
      follow_mapping(RecruitApply.where(recruit_id: recruit_ids, account: account_id, status: :rejected), :recruit_id)
    end

    private

    def follow_mapping(query, field)
      query.pluck(field).index_with(true)
    end
  end
end
