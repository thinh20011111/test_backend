# frozen_string_literal: true

class REST::GroupRelationshipSerializer < ActiveModel::Serializer
  attributes :id, :member, :admin, :moderator, :requested, :invited, :follow

  def id
    object.id.to_s
  end

  def member
    # abort instance_options[:relationships].inspect
    instance_options[:relationships].member_map[object.id] ? true : false
  end

  def admin
    instance_options[:relationships].admin_map[object.id] ? true : false
  end

  def moderator
    instance_options[:relationships].moderator_map[object.id] ? true : false
  end

  def requested
    instance_options[:relationships].requested_map[object.id] ? true : false
  end

  def invited
    instance_options[:relationships].invited_map[object.id] ? true : false
  end

  def follow
    instance_options[:relationships].follow_map[object.id] ? true : false
  end

end
