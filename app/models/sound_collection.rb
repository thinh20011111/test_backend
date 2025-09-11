# == Schema Information
#
# Table name: sound_collections
#
#  id         :bigint(8)        not null, primary key
#  page_id    :bigint(8)        not null
#  account_id :bigint(8)        not null
#  title      :string           not null
#  category   :integer          not null
#  genres     :integer          not null
#  moods      :integer          not null
#  durations  :integer          not null
#  vocals     :integer          not null
#  tempos     :integer          not null
#  url        :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class SoundCollection < ApplicationRecord
end
