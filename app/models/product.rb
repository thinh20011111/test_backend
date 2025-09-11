# == Schema Information
#
# Table name: products
#
#  id                  :bigint(8)        not null, primary key
#  account_id          :bigint(8)
#  page_id             :bigint(8)
#  title               :string           not null
#  product_images_id   :bigint(8)
#  product_video_id    :bigint(8)
#  description         :string
#  product_category_id :bigint(8)        not null
#  visibility          :integer          default("public"), not null
#  rating              :float            default(0.0)
#  sold                :integer          default(0)
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  rating_count        :integer          default(0)
#  rating_sum          :integer          default(0)
#  followers_count     :integer          default(0)
#  is_active           :boolean          default(TRUE)
#  brand_id            :bigint(8)
#  weight_package      :integer
#  length_package      :integer
#  width_package       :integer
#  height_package      :integer
#  pre_order           :boolean
#  condition           :string
#  days_to_ship        :integer
#  flash_sale_id       :bigint(8)
#  size_chart_id       :bigint(8)
#  bundle_deal_id      :bigint(8)
#  location            :jsonb
#
class Product < ApplicationRecord
  include Paginable
  include PgSearch::Model
  include ProductInteractions
  pg_search_scope :search_by_title, against: :title, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  include Cacheable
  belongs_to :product_category, optional: true
  belongs_to :page, optional: true
  belongs_to :brand, optional: true
  belongs_to :account, optional: true
  belongs_to :product_images, class_name: 'MediaAttachment', foreign_key: 'product_images_id', optional: true
  belongs_to :product_video, class_name: 'MediaAttachment', foreign_key: 'product_video_id', optional: true
  belongs_to :flash_sale, optional: true
  belongs_to :size_chart, optional: true
  belongs_to :bundle_deal, optional: true
  enum visibility: [:public, :friend, :private], _suffix: :visibility
  enum condition: {
    new_product: 'new_product',
    used_product: 'used_product',
  }
  has_many :product_options, dependent: :destroy
  has_many :product_variants, dependent: :destroy
  has_many :product_image_attachments, dependent: :destroy
  has_many :product_attribute_informations, dependent: :destroy
  accepts_nested_attributes_for :product_options, :product_variants, :product_images, :product_image_attachments, :product_attribute_informations
  validates :title, uniqueness: true, presence: true
  validates :product_images_id, presence: false
  validates :page_id, presence: true
  validates :brand_id, presence: true
  validates :weight_package, presence: true, on: :create
  validates :length_package, presence: true, on: :create
  validates :width_package, presence: true, on: :create
  validates :height_package, presence: true, on: :create
  has_many :product_follower, dependent: :destroy
  has_many :product_invitations, dependent: :destroy
  before_save :update_products_in_elasticsearch

  after_create :increment_products_count
  after_destroy :decrement_products_count
  after_commit :remove_relationship

  def increment_products_count
    page&.increment!(:products_count)
  end

  def decrement_products_count
    page&.decrement!(:products_count)
  end

  def remove_relationship
    Rails.cache.delete_matched("page_relationships:#{account_id}:#{page_id}")
  end

  cache_associated  :product_video,
                    :product_category,
                    :product_options,
                    page: [:avatar_attachment],
                    product_variants: [:image],
                    product_image_attachments: [:attachment]

  update_index('products', :self)

  def self.reload_stale_associations!(cached_items)
    cached_items.each do |item|
      item.association(:product_variants).reload
      item.association(:product_image_attachments).reload
    end
  end

  def update_products_in_elasticsearch
    ProductsIndex.update_documents(self)
  end
end
