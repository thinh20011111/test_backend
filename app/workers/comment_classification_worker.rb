# frozen_string_literal: true
class CommentClassificationWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  include RoutingHelper
  sidekiq_options queue: 'classification', retry: 20

  def perform(comment_id)
    @comment = Comment.find(comment_id)
    payload = {}
    payload_media = {}
    payload_detect_media = {}
    payload_detect_media['image_urls'] = []
    payload_detect_media['video_urls'] = []

    payload_media['image_urls'] = []
    payload_media['video_urls'] = []

    extra_body = if @comment.extra_body.instance_of?(String)
                   JSON.parse(@comment.extra_body).presence
                 else
                   @comment.extra_body.presence
                 end

    payload['text'] = @comment.content unless @comment.content.nil?
    payload['contents'] = []
    Rails.logger.info 'extract_urls' + @comment.content.gsub('www.', 'http://www.').inspect
    extract_urls = URI.extract(@comment.content.gsub('www.', 'http://www.'), /http(s)?/) if @comment.content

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
    @comment.comment_attachments.each do |media|
      if media.video?
        payload_media['video_urls'] << if !media.video_id.nil?
                                         ENV['PEERTUBE_PUBLIC'] + ENV['PEERTUBE_FOLDER_VIDEO'] + media.video_id + '/' + media.remote_url
                                       else
                                         full_asset_url(media.file.url(:original))
                                       end
      elsif media.image?
        payload_detect_media['image_urls'] << full_asset_url(media.file.url(:original))
        payload_media['image_urls'] << full_asset_url(media.file.url(:original))
      end
    end
    labels = []
    # res = predict(payload)
    # labels = res['labels'].uniq

    # if !labels.include?('doc_hai') && @comment.processing == 'done'
    #   Rails.logger.info 'Distribution comment' + payload_detect_media.inspect
    #   res_media = detect_media(payload_detect_media)

    #   if res_media.key?('valid') && !res_media['valid']
    #     labels << 'doc_hai'
    #   end
    # end

    # if !labels.include?('doc_hai') && @comment.processing == 'done'
    #   res_media = predict_media(payload_media)
    #   Rails.logger.info 'res_media' + res_media.inspect
    #   if res_media.key?('valid') && !res_media['valid']
    #     labels << 'doc_hai'
    #   else
    #     labels += res_media['classification']
    #   end
    # end

    if !labels.include?('doc_hai')
      parent = @comment.thread || @comment.status

      if AllowNotificationPost.where(account_id: @comment.status.account_id, status_id: @comment.status_id, allow: false).exists?
        LocalNotificationProducer.call({ receiver_account_id: parent.account_id, activity_id: @comment.id, activity_class_name: @comment.class.name, type: :comment })
      end

      @comment.push_recommendation

    else
      delete_at = Time.zone.now + 14.days
      @comment.update!(post_category_id: Status::CATEGORY_DOC_HAI)
      RemovalCommentWorker.perform_at(delete_at, @comment.id, immediate: true)

      # LocalNotificationWorker.perform_async(@comment.account_id, @comment.id, @comment.class.name, :bad_comment)

      LocalNotificationProducer.call({ receiver_account_id: @comment.account_id, activity_id: @comment.id, activity_class_name: @comment.class.name, type: :bad_comment })
    end

  # CommentWorker.perform_async(@comment.id)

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
end
