# == Schema Information
#
# Table name: event_categories
#
#  id         :bigint(8)        not null, primary key
#  text       :string           not null
#  code       :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class EventCategory < ApplicationRecord
end
