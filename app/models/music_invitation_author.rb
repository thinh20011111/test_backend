# == Schema Information
#
# Table name: music_invitation_authors
#
#  id                :bigint(8)        not null, primary key
#  music_id          :bigint(8)        not null
#  account_id        :bigint(8)        not null
#  target_account_id :bigint(8)        not null
#  page_owner_id     :bigint(8)        not null
#  status            :string           not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
class MusicInvitationAuthor < ApplicationRecord
    include Paginable
    after_commit :remove_relationship
    after_destroy :remove_notification
    enum status: {
        pending: 'Pending',
        rejected: 'Rejected',
        approved: 'Approved',
    }

    belongs_to :account
    belongs_to :target_account, class_name: 'Account'
    belongs_to :music
    belongs_to :page_owner, class_name: 'Page',  foreign_key: 'page_owner_id'

    def remove_relationship
        Rails.cache.delete_matched("music_relationship:#{target_account_id}:#{music_id}")
    end

    def remove_notification
        Notification.where(activity: self).destroy_all
    end
end
