class DeleteRecruitWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(recruit_id)
    recruit = Recruit.find_by(id: recruit_id)
    return unless recruit

    recruit.recruit_followers.destroy_all
    recruit.recruit_invitations.destroy_all
    recruit.recruit_applies.destroy_all

    Status.where(recruit_id: recruit.id) do |statuses|
      RemovalWorker.push_bulk(statuses) do |status|
        [status.id]
      end
    end

    recruit.destroy
  end
end
