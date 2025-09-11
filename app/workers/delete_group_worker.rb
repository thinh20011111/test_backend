class DeleteGroupWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(group_id)
    group = Group.find_by(id: group_id)
    return unless group

    Status.where(group_id: group.id).find_in_batches do |statuses|
      RemovalWorker.push_bulk(statuses) do |status|
        [status.id]
      end
    end
    group.group_accounts.destroy_all
    group.group_invitations.destroy_all
    group.page_groups.destroy_all
    group.group_join_requests.destroy_all
    group.group_status_alerts.destroy_all
    group.group_removed_accounts.destroy_all
    group.group_member_questions.destroy_all
    group.event_groups.destroy_all
    group.albums.destroy_all

    group.destroy
    group.destroy_team
  end
end
