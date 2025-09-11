# == Schema Information
#
# Table name: page_settings
#
#  id               :bigint(8)        not null, primary key
#  page_id          :bigint(8)        not null
#  visitor_posts    :integer          default("disable")
#  age_restrictions :integer          default("over17")
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
class PageSetting < ApplicationRecord
  enum visitor_posts: [:allow, :disable, :review], _suffix: :visitor_posts
  enum age_restrictions: [:public, :over17, :over18, :over21], _suffix: :age_restrictions
  belongs_to :page
end
