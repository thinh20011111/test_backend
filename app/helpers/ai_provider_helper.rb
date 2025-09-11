# frozen_string_literal: true

module AiProviderHelper
  def call_ai_provider(payload)
    case ENV['AI_PROVIDER']
    when 'gpt'
      call_gpt(payload)
    when 'gemini'
      call_gemini(payload)
    else
      raise 'Invalid AI_PROVIDER'
    end
  end

  def call_gpt(payload)
    response = HTTP.auth("Bearer #{ENV['OPENAI_API_KEY']}")
                   .post('https://api.openai.com/v1/chat/completions', json: {
                           model: 'gpt-4.1-nano',
                     messages: [payload],
                     temperature: 0.7,
                         })

    body = JSON.parse(response.body.to_s)
    content = body.dig('choices', 0, 'message', 'content')
    refusal = body.dig('choices', 0, 'message', 'refusal')
    # Nếu bị từ chối thì return kết quả mặc định
    if refusal || content.to_s.match?(/sorry|can't assist/i)
      return { 'categories' => ['Độc hại'] }
    end
    raw_content = content.strip
    clean_json = raw_content.gsub(/\A```json\s*|\s*```\z/, '')

    JSON.parse(clean_json)
  rescue JSON::ParserError => e
    Rails.logger.error("GPT JSON parse error: #{e.message}")
    { 'categories' => [], 'labels' => [] }
  rescue => e
    Rails.logger.error("GPT request error: #{e.message}")
    { 'categories' => [], 'labels' => [] }
  end

  def call_gemini(payload)
    response = HTTP.post("https://generativelanguage.googleapis.com/v1/models/gemini-2.0-flash:generateContent?key=#{ENV['GEMINI_API_KEY']}",
                         json: {
                           contents: [
                             {
                               parts: [
                                 { text: payload },
                               ],
                             },
                           ],
                         })

    body = JSON.parse(response.body.to_s)
    text_output = body.dig('candidates', 0, 'content', 'parts', 0, 'text')
    return { 'categories' => [], 'labels' => [] } if text_output.nil?

    if text_output.strip.start_with?('```json')
      text_output = text_output.gsub(/\A```json\s*/, '').gsub(/```$/, '').strip
    end

    JSON.parse(text_output)
  rescue JSON::ParserError => e
    Rails.logger.error("Gemini JSON parse error: #{e.message}")
    { 'categories' => [], 'labels' => [] }
  rescue => e
    Rails.logger.error("Gemini request error: #{e.message}")
    { 'categories' => [], 'labels' => [] }
  end
end
