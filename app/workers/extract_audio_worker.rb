# frozen_string_literal: true
class ExtractAudioWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options retry: false

  def perform(status_id)
    @status = Status.find(status_id)
    media_attachment = @status.media_attachments[0]
    temp_file = Tempfile.new([File.basename(media_attachment.file.path, '.*'), '.mp3'])
    FFMPEG::Movie.new(media_attachment.file.path).transcode(temp_file.path)
    audio_attachment = @status.account.media_attachments.create!(file: temp_file, thumbnail: media_attachment.thumbnail.path || File.new(media_attachment.file.path(:small)))
    media_attachment.update(audio_id: audio_attachment.id)
  end
end
