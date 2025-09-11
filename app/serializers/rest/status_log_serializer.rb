# frozen_string_literal: true

class REST::StatusLogSerializer < ActiveModel::Serializer
  attributes :id, :created_at, :backdated_time, :content, :visibility, :post_type, :in_reply_to_id, :course_id, :share_product_or_course, :count_report
  attribute :comment_type, if: :comment?
  attribute :post_type, if: :all_status_logs?
  attribute :in_reply_to_parent_id
  attribute :root_owner_id, if: :comment?
  attribute :in_reply_to_account, if: :reply_to_account?
  attribute :in_reply_to_page, if: :reply_to_page?
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :target_account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :page, serializer: REST::Lightweight::PageSerializer
  belongs_to :page_owner, serializer: REST::Lightweight::PageSerializer
  belongs_to :group, serializer: REST::Lightweight::GroupSerializer
  belongs_to :reblog, serializer: REST::Lightweight::StatusSerializer
  has_many :media_attachments, serializer: REST::Lightweight::StatusLogMediaAttachmentSerializer
  belongs_to :event, serializer: REST::Lightweight::EventSerializer
  belongs_to :project, serializer: REST::Lightweight::ProjectSerializer
  def id
    object.id.to_s
  end

  def in_reply_to_id
    object.in_reply_to_id&.to_s
  end

  def comment_type
    thread = object&.thread
    return 'user_comment_user' if !thread.present?
    from_page =  object.page_owner_id.present?
    to_page = thread.page_owner_id.present?
    user_self = object.account_id == thread.account_id
    page_self = object.page_owner_id == thread.page_owner_id
    type =  if thread.in_reply_to_id.nil?           #bình luận bài viết
              if !to_page                           #bình luận bài viết của user
                  from_page ? 'page_comment_user' : (user_self ? 'user_comment_self' : 'user_comment_user')
              else                                  #bình luận bài viết của page
                !from_page ? 'user_comment_page' : (page_self ? 'page_comment_self' : 'page_comment_page')
              end
            else                                    #phản hồi bình luận
              if !to_page                           #phản hồi bình luận của user
                from_page ? 'page_reply_user' : (user_self ? 'user_reply_self' : 'user_reply_user')
              else                                  #phản hồi bình luận của page
                !from_page ? 'user_reply_page' : (page_self ? 'page_reply_self' : 'page_reply_page')
              end
            end
    type   
  end

  def post_type
    type = 'share_post' if object.reblog_of_id.present?
    type ||= ['event', 'course', 'project', 'group', 'recruit', 'page', 'product', 'music'].find do |entity|
              object.send("shared_#{entity}_id").present?
            end&.then { |entity| "share_#{entity}" }
    type ||= ['event', 'group', 'course', 'project', 'page', 'target_account'].find do |entity|
                object.send("#{entity}_id").present?
              end&.then { |entity| "post_#{entity}" }
    type ||= 'post_status'
    type
  end


  def in_reply_to_parent_id
    object&.thread&.in_reply_to_id&.to_s
  end

  def root_owner_id
    root = object&.thread&.thread || object&.thread
    id = if root.present?
          root.page_owner_id || root.account_id
        else
          nil
        end
    id&.to_s
  end

  def in_reply_to_account
    reply_account = object&.thread&.account
    if reply_account.present?
      {
        id: reply_account[:id],
        username: reply_account[:username],
        display_name: reply_account[:display_name],
        avatar_static: reply_account[:avatar_static],
        gender: reply_account[:gender],
        locked: reply_account[:locked],
        relationships: relationships(reply_account)
      }
    else
      nil
    end
  end

  def in_reply_to_page
    if object&.thread&.page_owner.present?
      REST::Lightweight::PageSerializer.new(object&.thread&.page_owner, page_relationships: instance_options[:page_relationships])
    else
      nil
    end
  end

  def reply_to_account?
    comment? && object&.thread&.page_owner_id.nil?
  end

  def reply_to_page?
    comment? && object&.thread&.page_owner_id.present?
  end

  def comment?
    instance_options[:status_type] == 'comments'
  end

  def all_status_logs?
    instance_options[:status_type] == 'all_status_logs'
  end

  def relationships(reply_account)
    if current_user[:account_id] == reply_account[:id]
      nil
    else
      {
        following: instance_options[:account_relationships].following[reply_account[:id]] ? true : false,
        blocked_by: instance_options[:account_relationships].blocked_by[reply_account[:id]] ? true : false,
        blocking: instance_options[:account_relationships].blocking[reply_account[:id]] ? true : false,
      }
    end
  end

  def attributes(*args)
    super.reject { |k, v| v.blank? }
  end
end
