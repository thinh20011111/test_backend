# frozen_string_literal: true

class Api::V1::ReportViolationsController < Api::BaseController
  include Authorization
  before_action :require_user!

  def create
    if params[:entity_type] == 'Page' && Page.find_by(id: params[:entity_id])&.page_purpose == 'sell_products'
      raise Mastodon::ValidationError, 'Vui lòng tải lên hình ảnh minh chứng' unless params[:report_images].present?
      raise Mastodon::ValidationError, 'Số lượng hình ảnh tối đa là 6' if params[:report_images].size > 6
      image_attachment = []
      params[:report_images]&.each do |report_image|
        media = MediaAttachment.find_by!(account: current_account, id: report_image)
        media.update(attachment_linked: true)
        image_attachment << { media_attachment: media }
      end

      @report = ReportViolation.create!(report_params.merge(account: current_account, report_violation_attachments_attributes: image_attachment))
    elsif params[:entity_type] == 'Music' && Music.where(id: params[:entity_id], page_owner_id: PageAccount.where(account_id: current_account.id, role: [:admin, :moderator, :owner]).select(:page_id)).exists?
      raise Mastodon::ValidationError, 'Không thể báo cáo bài hát của mình'
    else
      # @report = ReportViolation.create!(report_params.merge(account: current_account))
      klass = report_params[:entity_type].classify.safe_constantize
      raise Mastodon::ValidationError, 'Loại dữ liệu không hợp lệ' if klass.nil?

      entity = klass.find_by(id: report_params[:entity_id])
      raise Mastodon::ValidationError, 'Dữ liệu không hợp lệ' if entity.nil?

      report_category = ReportCategory.find(params[:report_category_id])
      if report_params[:entity_type] == 'Comment'
        ReportManagementProducer.call(
          reportType: convert_entity_name,
          reported_id: {
            id_comment: entity.id.to_s,
            id_post: entity.status_id.to_s,
            email: entity.account.user.email,
            content: entity.text,
          },
          reporterName: {
            id: current_account.id.to_s,
            name: current_account.display_name,
            reporterEmail: current_user.email,
          },
          reason: report_category.text,
          detailedReason: report_params[:note]
        )
      else
        entity_account = if report_params[:entity_type] == 'Account'
                           entity
                         else
                           entity.account
                         end

        ReportManagementProducer.call(
          reportType: convert_entity_name,
          reported_id: {
            id: params[:entity_id],
            name: entity_account.display_name,
            email: entity_account.user.email,
          },
          reporterName: {
            id: current_account.id.to_s,
            name: current_account.display_name,
            reporterEmail: current_user.email,
          },
          reason: report_category.text,
          detailedReason: report_params[:note]
        )
      end

    end
    if %w(Page Account Group).include?(params[:entity_type])
      entity_class = params[:entity_type].constantize
      entity_class.find_by(id: params[:entity_id])&.increment!('count_report')
    end
    # notify_staff!
    render_empty_success
  end

  private

  def report_params
    params.permit(:entity_id, :entity_type, :report_category_id, :note)
  end

  def convert_entity_name
    case params[:entity_type]
    when 'Page', 'Event', 'Group', 'Recruit', 'Project', 'Comment', 'Tag'
      params[:entity_type].to_s.downcase
    when 'Account'
      'user'
    when 'Status'
      'content'
    when 'Music'
      'song'
    else
      raise Mastodon::ValidationError, 'Loại entity không hợp lệ'
    end
  end

  def notify_staff!
    User.staff.includes(:account).each do |u|
      next unless u.allows_report_emails?
      AdminMailer.new_report(u.account, @report).deliver_later
    end
  end
end
