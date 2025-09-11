# == Schema Information
#
# Table name: report_categories
#
#  id          :bigint(8)        not null, primary key
#  text        :string           not null
#  code        :string
#  description :string
#  parent_id   :bigint(8)
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  type_report :string
#
class ReportCategory < ApplicationRecord
  include Cacheable
  belongs_to :parent, class_name: 'ReportCategory', optional: true
  has_many :children, class_name: 'ReportCategory', foreign_key: :parent_id, inverse_of: :parent, dependent: :destroy
end
