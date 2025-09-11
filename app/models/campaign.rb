# == Schema Information
#
# Table name: campaigns
#
#  id                :bigint(8)        not null, primary key
#  account_id        :bigint(8)
#  title             :string           not null
#  start_date        :datetime         not null
#  due_date          :datetime         not null
#  description       :string
#  banner_id         :bigint(8)
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  status            :string
#  position          :float
#  campaign_type     :string
#  page_id           :bigint(8)
#  campaign_category :string
#  banner_id_2       :bigint(8)
#  banner_id_3       :bigint(8)
#
class Campaign < ApplicationRecord
  include Paginable
  include Cacheable
  include PgSearch::Model
  pg_search_scope :search_by_title, against: :title, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  belongs_to :account
  belongs_to :first_banner, class_name: 'MediaAttachment', foreign_key: 'banner_id', dependent: :destroy
  belongs_to :second_banner, class_name: 'MediaAttachment', foreign_key: 'banner_id_2', dependent: :destroy, optional: true
  belongs_to :third_banner, class_name: 'MediaAttachment', foreign_key: 'banner_id_3', dependent: :destroy, optional: true
  belongs_to :page, optional: true
  has_many :flash_sales, dependent: :destroy
  enum campaign_type: {
    flash_sale: 'flash_sale',
    emso_campaign: 'emso_campaign',
    shop_campaign: 'shop_campaign',
  }
  enum status: {
    upcoming: 'upcoming',
    now: 'now',
    past: 'past',
  }

  after_save :scheduler_start_campaign

  def scheduler_start_campaign
    logger = Logger.new('log/scheduler_start_campaign.log')
    logger.info("data: #{start_date}, #{start_date},  #{id} ")
    if campaign_type == 'flash_sale'
      StartCampaignFlashSaleWorker.perform_at(start_date, id)
      FinishCampaignFlashSaleWorker.perform_at(due_date, id)
    end
  end
end
