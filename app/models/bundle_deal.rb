# == Schema Information
#
# Table name: bundle_deals
#
#  id               :bigint(8)        not null, primary key
#  account_id       :bigint(8)
#  page_id          :bigint(8)
#  name             :string           not null
#  start_time       :datetime         not null
#  end_time         :datetime         not null
#  bundle_deal_type :string           not null
#  purchase_limit   :integer          not null
#  status           :string           not null
#  tier_1           :string           default([]), is an Array
#  tier_2           :string           default([]), is an Array
#  tier_3           :string           default([]), is an Array
#  product_ids      :bigint(8)        default([]), is an Array
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
class BundleDeal < ApplicationRecord
  include Paginable
  include PgSearch::Model
  pg_search_scope :search_by_title, against: :name, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  include Cacheable
  belongs_to :page
  belongs_to :account
  enum bundle_deal_type: {
    percentage_off: 'percentage_off',
    fixed_amount_off: 'fixed_amount_off',
    bundle_price: 'bundle_price',
  }

  enum status: {
    upcoming: 'upcoming',
    now: 'now',
    past: 'past',
  }

  after_save :scheduler_start_bundle_deals
  after_destroy :destroy_scheduler_bundle_deals

  def scheduler_start_bundle_deals
    logger = Logger.new('log/scheduler_start_campaign.log')
    logger.info("data: #{start_time}, #{end_time},  #{id} ")
    StartBundleDealWorker.perform_at(start_time, id)
    FinishBundleDealWorker.perform_at(end_time, id)
  end

  after_destroy :destroy_scheduler_bundle_deals
  def destroy_scheduler_bundle_deals
    job_start_id = StartBundleDealWorker.perform_at(start_time, id)
    job_finish_id = FinishBundleDealWorker.perform_at(end_time, id)
    Sidekiq::ScheduledSet.new.find_job(job_start_id).try(:delete)
    Sidekiq::ScheduledSet.new.find_job(job_finish_id).try(:delete)
  end
end
