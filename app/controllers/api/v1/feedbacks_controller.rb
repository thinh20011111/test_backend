# frozen_string_literal: true

class Api::V1::FeedbacksController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :validate_user!

  def create
    @media_attachments = current_account.media_attachments.where(status_id: nil, id: params[:media_attachment_ids])
    raise Mastodon::ValidationError, 'Không được vượt quá 10 file đính kèm' if @media_attachments.count > 10
    category = FeedbackCategory.find(params[:feedback_category_id])
    image_urls = []
    @media_attachments.each do |media_attachment|
      s3_object = media_attachment.file.s3_object

      # Copy sang key mới
      new_key = ENV['S3_FOLDER_PORTAL'].to_s + '/' + s3_object.key

      new_object = s3_object.bucket.object(new_key)

      # Thực hiện copy
      puts "#{ENV['PAPERCLIP_PREFIX'].to_s.empty? ? '' : ENV['PAPERCLIP_PREFIX'] + '/'}#{s3_object.bucket_name}/#{s3_object.key}"
      new_object.copy_from(copy_source: "#{ENV['PAPERCLIP_PREFIX'].to_s.empty? ? '' : ENV['PAPERCLIP_PREFIX'] + '/'}#{s3_object.bucket_name}/#{s3_object.key}")

      image_urls << new_object.public_url
      # Xoá object cũ
      # s3_object.delete
    end
    payload =
      {
        "id": current_account.id.to_s,
        "full_name": current_account.display_name,
        "email": current_user.email,
        "subject": params['feedback_type'],
        "type": 'feedback',
        "feature_type":  category&.text,
        "detailed_description": params[:description],
        "attachment_url": image_urls,

      }
    ContactMessageProducer.call(payload)

    render json: []
  end

  private

  def feedback_params
    params.permit(:feedback_category_id, :description, :feedback_type, :media_attachment_ids, :entity_id)
  end
end
