# frozen_string_literal: true

class AutoCommentWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options queue: 'suggestion'

  def perform(status_id)
    status = Status.find(status_id)
    page = Page.find(ENV['PAGE_EMSO'])
    account = page.account
    text = 'Cảm ơn bạn đã trải nghiệm EMSO - Mạng xã hội vì người Việt. Hãy chung tay xây dựng nên một Mạng xã hội mang lại nhiều giá trị lợi ích nhất cho Cộng đồng bạn nhé!'
    CreateCommentService.new.call(account, status, text: text, page_id: page.id, page_owner_id: page.id)
  rescue ActiveRecord::RecordNotFound
    true
  end
end
