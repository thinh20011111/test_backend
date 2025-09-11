class GenerateCommentsWorker
  require 'faker'
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  sidekiq_options queue: :default, retry: 3

  def perform(batch_size = 1000, max_status = 100_000, comment_per_status = 10)
    processed_status = 0
    account_ids = Account.pluck(:id) # Lấy danh sách ID một lần để tối ưu

    Status.where(in_reply_to_id: nil, visibility: :public)
          .order(id: :desc)
          .limit(max_status)
          .find_in_batches(batch_size: batch_size) do |statuses|
      break if processed_status >= max_status

      statuses.each do |status|
        break if processed_status >= max_status

        comment_per_status.times do
          text = Faker::Lorem.sentence(word_count: rand(5..40))

          CreateCommentService.new.call(
            Account.find(account_ids.sample),
            status,
            text: text,
            thread: nil,
            media_ids: [],
            page_owner_id: nil,
            tags: [],
            sensitive: [true, false].sample,
            spoiler_text: Faker::Lorem.word,
            idempotency: SecureRandom.uuid,
            extra_body: nil
          )
        rescue => e
          Rails.logger.error "⚠️ Lỗi khi tạo comment: #{e.message}"
          next
        end

        processed_status += 1
      end

      Rails.logger.info "✅ Đã tạo #{processed_status * comment_per_status} comment"
    end
  end
end
