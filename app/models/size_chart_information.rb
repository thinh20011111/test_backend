# == Schema Information
#
# Table name: size_chart_informations
#
#  id             :bigint(8)        not null, primary key
#  size_chart_id  :bigint(8)
#  measurement_id :bigint(8)
#  title          :string
#  value          :string
#  line           :string
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#
class SizeChartInformation < ApplicationRecord
  belongs_to :size_chart, optional: true
  belongs_to :measurement, optional: true
  validates :line, uniqueness: { scope: [:measurement_id, :size_chart_id] }
  validates :value, uniqueness: { scope: [:measurement_id, :size_chart_id, :line] }
end
