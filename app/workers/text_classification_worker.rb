# frozen_string_literal: true
class TextClassificationWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  include RoutingHelper
  include AiProviderHelper
  sidekiq_options queue: 'classification', retry: 20

  def perform(status_id)
    @status = Status.find(status_id)
    return if @status.processing != 'done'
    payload = {}
    payload_media = {}
    payload_detect_media = {}
    payload_detect_media['image_urls'] = []
    payload_detect_media['video_urls'] = []

    payload_media['image_urls'] = []
    payload_media['video_urls'] = []

    extra_body = if @status.extra_body.instance_of?(String)
                   JSON.parse(@status.extra_body).presence
                 else
                   @status.extra_body.presence
                 end

    payload['text'] = @status.content unless @status.content.nil?
    payload['contents'] = []
    Rails.logger.info 'extract_urls' + @status.content.gsub('www.', 'http://www.').inspect
    extract_urls = URI.extract(@status.content.gsub('www.', 'http://www.'), /http(s)?/) if @status.content

    extract_urls.each do |extract_url|
      extract_url = escape(extract_url) unless extract_url.ascii_only?
      payload['contents'] += fetch_url(extract_url)
      main_uri = Addressable::URI.parse(extract_url)
      if main_uri.host
        main_url = main_uri.scheme + '://' + main_uri.host
        payload['contents'] += fetch_url(main_url)
      end
    end
    unless extra_body.nil?
      payload['title'] = extra_body['title']
      payload['description'] = extra_body['description']

      payload_media['image_urls'] << extra_body['url'] if extra_body['url'].present? && extra_body['url'] =~ /\Ahttps?:\/\/[\S]+\z/

      uri = Addressable::URI.parse(extra_body['link'])
      url = uri.scheme + '://' + uri.host
      if url != extra_body['link']
        payload['contents'] += fetch_url(url)
      end
    end
    @status.media_attachments.each do |media|
      if media.video?
        payload_media['video_urls'] << if !media.video_id.nil?
                                         ENV['PEERTUBE_PUBLIC'] + ENV['PEERTUBE_FOLDER_VIDEO'] + media.video_id + '/' + media.remote_url
                                       else
                                         full_asset_url(media.file.url(:original))
                                       end
        payload_media['image_urls'] << ENV['PEERTUBE_PUBLIC'] + ENV['PEERTUBE_FOLDER_PREVIEW'] + media.thumbnail_remote_url
      elsif media.image?
        payload_detect_media['image_urls'] << full_asset_url(media.file.url(:original))
        payload_media['image_urls'] << full_asset_url(media.file.url(:original))
      end
    end

    Rails.logger.info "payload_detect_media['image_urls']: #{payload_detect_media['image_urls'].inspect}"
    Rails.logger.info "payload_media['image_urls']: #{payload_media['image_urls'].inspect}"

    # res = predict(payload)
    # labels = res['labels'].uniq

    # if !labels.include?('doc_hai') && @status.processing == 'done'
    #   Rails.logger.info 'Distribution status' + payload_detect_media.inspect
    #   res_media = detect_media(payload_detect_media)

    #   if res_media.key?('valid') && !res_media['valid']
    #     labels << 'doc_hai'
    #   end
    # end

    categories_ai, ai_labels = classify_by_ai(payload.merge(image_urls: payload_media['image_urls']))
    puts categories_ai
    post_category = PostCategory.where(name: categories_ai).first

    @status.update!(post_category_id: post_category&.id || Status::CATEGORY_UNKNOW, related_category: ai_labels)
    @status.media_attachments.each do |media|
      media.update!(post_category_id: post_category&.id)
    end

    @status.push_content_service(categories_ai.reject! { |c| c == 'unknown' } || categories_ai, ai_labels)
    if post_category&.id == Status::CATEGORY_DOC_HAI
      LocalNotificationProducer.call({ receiver_account_id: @status.account_id, activity_id: @status.id, activity_class_name: @status.class.name, type: :bad_status })

    elsif @status.group_id.present? && @status.group.group_accounts.where(role: :member, account_id: @status.account_id).exists? && (@status.pending_visibility? && @status.processing.to_s == 'done')
      @status.group.group_accounts.where(role: [:admin, :moderator]).select(:id, :account_id).reorder(nil).find_in_batches do |followers|
        followers.each do |follower|
          LocalNotificationProducer.call({ receiver_account_id: follower.account_id, activity_id: @status.id, activity_class_name: @status.class.name, type: @status.pending_visibility? ? :pending_status : :group_status_posted })
        end
      end
    else
      Trends.tags.register(@status)
      LinkCrawlWorker.perform_async(@status.id)
      Rails.logger.info 'distribution_status ' + @status.distribution_status?.inspect
      if [:default, :watch, :moment].include?(@status.post_type.to_sym) && @status.target_account_id == @status.account_id && !Status.where('id < ?', @status.id).where(account_id: @status.account_id, post_type: [:default, :watch, :moment], target_account_id: @status.account_id).exists?
        AutoCommentWorker.new.perform(@status.id)
      end

      if (@status.distribution_status? || (@status.target_account_id.present? && @status.target_account_id != @status.account_id)) && !@status.scheduled_visibility?
        if @status.page_owner_id.nil?
          @status.account.account_stat.update(last_distribution_at: @status.created_at)
        else
          @status.page_owner.update(last_distribution_at: @status.created_at)
        end
        if @status.push_gorse?
          # Đẩy sang gorse + phân phối trực tiếp
          DistributionWorker.perform_async(@status.id)
        end
        DistributionProducer.call({ "id": @status.id, "status": 'safe' })
        RandomReactionWorker.new.perform(@status.id) if @status.public_visibility? && !@status.reply?
        # end
      end
      # CommentWorker.perform_async(@status.id) if @status.reply?
      # ActivityPub::DistributionWorker.perform_async(@status.id)

      PollExpirationNotifyWorker.perform_at(@status.poll.expires_at, @status.poll.id) if @status.poll

    end
  # StatusesIndex.import! @status
  rescue ActiveRecord::RecordNotFound
    true
  end

  def predict(payload)
    python_url = ENV['END_POINT_PYTHON'] + '/predict'
    HTTP.post(python_url, json: payload).parse
  end

  def detect_media(payload)
    python_url = ENV['END_POINT_PYTHON_DETECT_MEDIA'] + '/predict'
    HTTP.post(python_url, json: payload).parse
  end

  def predict_media(payload)
    python_url = ENV['END_POINT_PYTHON_MEDIA'] + '/predict'
    HTTP.post(python_url, json: payload).parse
  end

  def fetch_url(url)
    title = ''
    description = ''
    @html = URI.open(url,
                     'User-Agent' => 'PostmanRuntime/7.29.2') do |f|
      f.read
    end
    doc = Nokogiri::HTML(@html)

    title = doc.at('meta[property="og:title"]')['content'] if doc.at('meta[property="og:title"]')
    title = doc.at('meta[name="title"]')['content'] if doc.at('meta[name="title"]') && title&.empty?

    title ||= doc.at('title').text if doc.at('title')

    description = doc.at('meta[property="og:description"]')['content'] if doc.at('meta[property="og:description"]')
    description = doc.at('meta[name="description"]')['content'] if doc.at('meta[name="description"]') && description&.empty?
    description = doc.at('description').text if doc.at('description') && description&.empty?
    [title, description]
  rescue Exception => e
    [title, description]
  end

  def escape(str)
    alpha = 'a-zA-Z'
    alnum = "#{alpha}\\d"
    unreserved = "\\-_.!~*'()#{alnum}"
    reserved = ';/?:@&=+$,\\[\\]'
    unsafe = Regexp.new("[^#{unreserved}#{reserved}]")
    str.gsub(unsafe) do
      us = $&
      tmp = ''
      us.each_byte do |uc|
        tmp << sprintf('%%%02X', uc)
      end
      tmp
    end.force_encoding(Encoding::US_ASCII)
  end

  def classify_by_ai(payload)
    prompt = build_prompt(payload)

    ai_result = call_ai_provider(prompt)
    raw_categories = ai_result['categories'] || []
    labels = ai_result['labels'] || []

    [raw_categories, labels]
  rescue => e
    Rails.logger.error("AI classification failed: #{e.message}")
    [[], []]
  end

  def build_prompt(payload)
    text = payload['text']
    contents = payload['contents'] || []
    full_text = [text, *contents].join("\n")
    image_links = payload[:image_urls] || []

    categories = PostCategory.pluck(:name)
    categories_list = categories.map { |c| "- #{c}" }.join("\n")

    prompt_text = <<~PROMPT
      You are an AI tasked with classifying social media posts.

      Below is the post information:
      - Content:
      #{full_text}

      #{image_links.any? && ENV['AI_PROVIDER'] == 'gemini' ? "Attached images:\n#{image_links.join("\n")}" : ''}

      List of valid categories (choose only ONE from the list below):
      #{categories_list}

      Special instructions:
      - Only classify content as 'Độc hại' if it contains nudity, sexual content.
      - You must always return BOTH `categories` and `labels` in the output.
      - `categories`: Choose exactly 1 category from the provided list.
      - `labels`: Choose 1 to 3 short, descriptive Vietnamese labels that summarize the post's content. Labels must not duplicate the selected category and must not be repeated.

      Additional rules:
      - If unsure about the category, select the most appropriate one from the list.
      - If labels cannot be directly determined, extract from any relevant hashtags.
      - If the content is not in Vietnamese, you must still provide Vietnamese labels.
      If the category cannot be determined or if unsure, use:
      ```json
      {
        "categories": ["unknown"],
        "labels": ["<label 1>", "<label 2>", "<label 3>"]
      }
      ```
      Respond ONLY with pure JSON (no explanations, no extra text). Follow this exact format:

      {
        "categories": ["<one of the categories above>"],
        "labels": ["<label 1>", "<label 2>", "<label 3>"]
      }
    PROMPT
    if ENV['AI_PROVIDER'] == 'gpt'
      content = [
        {
          type: 'text',
          text: "🔎 #{prompt_text}",
        },
      ]
      image_links.each do |url|
        content << {
          type: 'image_url',
          image_url: {
            url: url,
          },
        }
      end

      {
        role: 'user',
        content: content,
      }
    else
      prompt_text
    end
  end
end
