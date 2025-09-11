class DeleteProjectWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(project_id)
    project = Project.find_by(id: project_id)
    return unless project

    project.project_invitations.destroy_all
    project.project_followers.destroy_all
    project.faqs.destroy_all
    project.project_hosts.destroy_all
    project.project_invitation_hosts.destroy_all
    project.project_pages.destroy_all
    project.project_groups.destroy_all

    Status.where(project_id: project.id) do |statuses|
      RemovalWorker.push_bulk(statuses) do |status|
        [status.id]
      end
    end

    project.destroy
  end
end
