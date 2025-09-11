require 'open-uri'
require 'nokogiri'

class Api::V1::FetchURLController < Api::BaseController
  def grab
    data = []
    urls = params.fetch('urls')
    urls.each do |url|
      url = escape(url) unless url.ascii_only?
      exact_url = url
      if url.index('www') == 0
        exact_url = 'http://' + url
      end

      @html = URI.open(exact_url,
                       'User-Agent' => 'PostmanRuntime/7.29.2') do |f|
        f.read
      end
      title = ''
      description = ''
      doc = Nokogiri::HTML(@html)
      title = doc.at('meta[property="og:title"]')['content'] if doc.at('meta[property="og:title"]')
      title ||= doc.at('title').text if doc.at('title')
      description = doc.at('meta[property="og:description"]')['content'] if doc.at('meta[property="og:description"]')
      description = doc.at('meta[name="description"]')['content'] if doc.at('meta[name="description"]') && description.empty?

      description = doc.at('description').text if doc.at('description') && description.empty?

      img = doc.at('meta[property="og:image"]')
      img ||= doc.at('meta[property="og:image:url"]')

      img_url = img['content'] if img
      exact_url = doc.at('meta[property="og:url"]')['content'] if doc.at('meta[property="og:url"]')
      exact_url = doc.at('link[rel="canonical"]')['href'] if doc.at('link[rel="canonical"]')
      data.append({
                    'title': title,
          'description': description,
          'url': img_url,
          'link': exact_url,
                  })
    end
    render json: data
  rescue OpenURI::HTTPError => e
    render json: { errors: e }, status: 422
  end

  def test2
    render json: []
  end

  private

  def valid_url?(url)
    url.slice(URI::DEFAULT_PARSER.make_regexp(%w(http https))) == url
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
