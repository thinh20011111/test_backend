# frozen_string_literal: true

class REST::AccountSettingSerializer < ActiveModel::Serializer
  attributes :allow_post_status, :allow_view_status, :monitored_keywords, :allow_tagging,
             :allow_view_tagging, :review_tag_on_profile, :review_tag_on_feed, :friend_list_visibility,
             :allow_call_sound, :allow_chat_sound, :auto_open_chatbox, :follower_visibility, :following_visibility,
             :who_can_follow_me, :public_post_comment, :public_post_notification, :public_profile_info, :off_preview, 
             :comment_ranking
end
