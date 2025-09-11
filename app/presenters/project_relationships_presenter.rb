# frozen_string_literal: true

class ProjectRelationshipsPresenter
  attr_reader :invitation_follow_project, :follow_project, :host_project, :invitation_host_project, :backer_project

  def initialize(project_ids, current_account_id, **options)
    if project_ids.empty?
      @invitation_follow_project = {}
      @follow_project = {}
      @host_project = {}
      @invitation_host_project = {}
      @backer_project = {}
      return
    end
    @project_ids = project_ids.map { |a| a.is_a?(Project) ? a.id : a.to_i }
    @current_account_id = current_account_id

    @invitation_follow_project = cached[:invitation_follow_project].merge(Project.invitation_follow_project(@uncached_project_ids, @current_account_id))
    @follow_project = cached[:follow_project].merge(Project.follow_project(@uncached_project_ids, @current_account_id))
    @host_project = cached[:host_project].merge(Project.host_project(@uncached_project_ids, @current_account_id))
    @invitation_host_project = cached[:invitation_host_project].merge(Project.invitation_host_project(@uncached_project_ids, @current_account_id))
    @backer_project = cached[:backer_project].merge(Project.backer_project(@uncached_project_ids, @current_account_id))

    cache_uncached!

    @invitation_follow_project.merge!(options[:invitation_follow_project] || {})
    @follow_project.merge!(options[:follow_project] || {})
    @host_project.merge!(options[:host_project] || {})
    @invitation_host_project.merge!(options[:invitation_host_project] || {})
    @backer_project.merge!(options[:invitation_host_project] || {})
  end

  private

  def cached
    return @cached if defined?(@cached)

    @cached = {
      invitation_follow_project: {},
      follow_project: {},
      host_project: {},
      invitation_host_project: {},
      backer_project: {},
    }

    @uncached_project_ids = []

    @project_ids.each do |project_id|
      maps_for_account = Rails.cache.read("project_relationship:#{@current_account_id}:#{project_id}")
      if maps_for_account.is_a?(Hash)
        @cached.deep_merge!(maps_for_account)
      else
        @uncached_project_ids << project_id
      end
    end

    @cached
  end

  def cache_uncached!
    @uncached_project_ids.each do |project_id|
      maps_for_project = {
        invitation_follow_project: { project_id => invitation_follow_project[project_id] },
        follow_project: { project_id => follow_project[project_id] },
        host_project: { project_id => host_project[project_id] },
        invitation_host_project: { project_id => invitation_host_project[project_id] },
        backer_project: { project_id => backer_project[project_id] },
      }
      Rails.cache.write("project_relationship:#{@current_account_id}:#{project_id}", maps_for_project, expires_in: 1.day)
    end
  end
end
