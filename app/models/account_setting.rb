# == Schema Information
#
# Table name: account_settings
#
#  id                       :bigint(8)        not null, primary key
#  account_id               :bigint(8)        not null
#  allow_post_status        :integer          not null
#  allow_view_status        :integer          not null
#  monitored_keywords       :string           default([]), is an Array
#  allow_tagging            :integer          not null
#  allow_view_tagging       :integer          not null
#  review_tag_on_profile    :boolean          default(FALSE)
#  review_tag_on_feed       :boolean          default(FALSE)
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  friend_list_visibility   :integer
#  allow_call_sound         :boolean          default(TRUE)
#  allow_chat_sound         :boolean          default(TRUE)
#  auto_open_chatbox        :boolean          default(TRUE)
#  follower_visibility      :integer
#  following_visibility     :integer
#  who_can_follow_me        :integer          default("public")
#  public_post_comment      :integer          default("public")
#  public_post_notification :integer          default("public")
#  public_profile_info      :integer          default("public")
#  off_preview              :boolean          default(TRUE)
#  comment_ranking          :boolean          default(FALSE)
#
class AccountSetting < ApplicationRecord
  belongs_to :account

  enum allow_post_status: [:friend, :private], _suffix: :allow_post_status
  enum allow_view_status: [:public, :friend, :private], _suffix: :allow_view_status
  enum allow_tagging: [:public, :friend_of_friend, :private], _suffix: :allow_tagging
  enum allow_view_tagging: [:friend, :private], _suffix: :allow_view_tagging
  enum friend_list_visibility: [:public, :friend, :private], _suffix: :friend_list_visibility
  enum follower_visibility: [:public, :friend, :private], _suffix: :follower_visibility
  enum following_visibility: [:public, :friend, :private], _suffix: :following_visibility

  enum who_can_follow_me: [:public, :friend], _suffix: :follow_me
  enum public_post_comment: [:public, :friend_of_friend, :friend], _suffix: :post_comment
  enum public_post_notification: [:public, :friend_of_friend, :private], _suffix: :post_notification
  enum public_profile_info: [:public, :friend_of_friend, :friend], _suffix: :profile_info
end
