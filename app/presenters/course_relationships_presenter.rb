# frozen_string_literal: true

class CourseRelationshipsPresenter
  attr_reader :follow_course, :host_course, :invitation_host_course, :participant_course

  def initialize(course_ids, current_account_id, **options)
    @course_ids = course_ids.map { |a| a.is_a?(Course) ? a.id : a.to_i }
    @current_account_id = current_account_id

    @follow_course = cached[:follow_course].merge(Course.follow_course(@uncached_course_ids, @current_account_id))
    @host_course = cached[:host_course].merge(Course.host_course(@uncached_course_ids, @current_account_id))
    @invitation_host_course = cached[:invitation_host_course].merge(Course.invitation_host_course(@uncached_course_ids, @current_account_id))
    @participant_course = cached[:participant_course].merge(Course.participant_course(@uncached_course_ids, @current_account_id))

    cache_uncached!

    @follow_course.merge!(options[:follow_course] || {})
    @host_course.merge!(options[:host_course] || {})
    @invitation_host_course.merge!(options[:invitation_host_course] || {})
    @participant_course.merge!(options[:participant_course] || {})
  end

  private

  def cached
    return @cached if defined?(@cached)

    @cached = {
      follow_course: {},
      host_course: {},
      invitation_host_course: {},
      participant_course: {},
    }

    @uncached_course_ids = []

    @course_ids.each do |course_id|
      maps_for_account = Rails.cache.read("course_relationship:#{@current_account_id}:#{course_id}")
      if maps_for_account.is_a?(Hash)
        @cached.deep_merge!(maps_for_account)
      else
        @uncached_course_ids << course_id
      end
    end

    @cached
  end

  def cache_uncached!
    @uncached_course_ids.each do |course_id|
      maps_for_course = {
        follow_course: { course_id => follow_course[course_id] },
        host_course: { course_id => host_course[course_id] },
        invitation_host_course: { course_id => invitation_host_course[course_id] },
        participant_course: { course_id => participant_course[course_id] },
      }
      Rails.cache.write("course_relationship:#{@current_account_id}:#{course_id}", maps_for_course, expires_in: 1.day)
    end
  end
end
