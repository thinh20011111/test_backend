# frozen_string_literal: true
# == Schema Information
#
# Table name: media_attachments
#
#  id                          :bigint(8)        not null, primary key
#  status_id                   :bigint(8)
#  file_file_name              :string
#  file_content_type           :string
#  file_file_size              :integer
#  file_updated_at             :datetime
#  remote_url                  :string           default(""), not null
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  shortcode                   :string
#  type                        :integer          default("image"), not null
#  file_meta                   :json
#  account_id                  :bigint(8)
#  description                 :text
#  scheduled_status_id         :bigint(8)
#  blurhash                    :string
#  processing                  :integer
#  file_storage_schema_version :integer
#  thumbnail_file_name         :string
#  thumbnail_content_type      :string
#  thumbnail_file_size         :integer
#  thumbnail_updated_at        :datetime
#  thumbnail_remote_url        :string
#  status_media_id             :bigint(8)
#  album_id                    :bigint(8)
#  frame_id                    :bigint(8)
#  show_url                    :text
#  video_id                    :string
#  audio_id                    :bigint(8)
#  position                    :float
#  attachment_linked           :boolean          default(FALSE)
#  overlay_file_name           :string
#  overlay_content_type        :string
#  overlay_file_size           :bigint(8)
#  overlay_updated_at          :datetime
#  sound_id                    :bigint(8)
#  low_quality_video           :string
#  owner_type                  :string
#  owner_id                    :bigint(8)
#  post_type                   :integer
#  visibility                  :integer
#  post_category_id            :bigint(8)
#

class MediaAttachment < ApplicationRecord
  self.inheritance_column = nil
  include Paginable
  include Attachmentable
  include RoutingHelper
  include Cacheable

  # after_update_commit  :increment_counter_caches
  after_destroy_commit :decrement_counter_caches
  after_destroy_commit :remove_status_media
  before_save :update_show_url, if: :will_save_change_to_show_url?

  enum type: [:image, :gifv, :video, :unknown, :audio, :model_3d, :document]
  enum processing: [:queued, :in_progress, :complete, :failed], _prefix: true
  enum post_type: [:default, :watch, :moment, :group_banner, :account_avatar, :account_banner, :page_avatar, :page_banner, :question, :event_banner, :recruit_shared, :project_banner, :project_shared, :event_shared, :event_created, :target, :livestream, :rating]
  enum visibility: [:public, :friend, :private, :direct, :limited, :private_group, :pending, :rejected, :scheduled, :draft], _suffix: :visibility
  MAX_DESCRIPTION_LENGTH = 1_500

  IMAGE_FILE_EXTENSIONS = %w(.jpg .jpeg .png .gif .webp).freeze
  VIDEO_FILE_EXTENSIONS = %w(.webm .mp4 .m4v .mov).freeze
  AUDIO_FILE_EXTENSIONS = %w(.ogg .oga .mp3 .wav .flac .opus .aac .m4a .3gp .wma).freeze
  MODEL_3D_FILE_EXTENSIONS = %w(.glb .gltf).freeze
  DOCUMENT_FILE_EXTENSIONS = %w(.doc .docx .pdf .xlsx .xls .pptx .ppt).freeze

  META_KEYS = %i(
    focus
    colors
    original
    small
  ).freeze

  IMAGE_MIME_TYPES             = %w(image/jpeg image/png image/gif image/webp).freeze
  VIDEO_MIME_TYPES             = %w(video/webm video/mp4 video/quicktime video/ogg).freeze
  VIDEO_CONVERTIBLE_MIME_TYPES = %w(video/webm video/quicktime).freeze
  AUDIO_MIME_TYPES             = %w(audio/wave audio/wav audio/x-wav audio/x-pn-wave audio/ogg audio/vorbis audio/mpeg audio/mp3 audio/webm audio/flac audio/aac audio/m4a audio/x-m4a audio/mp4 audio/3gpp video/x-ms-asf).freeze
  MODEL_3D_MIME_TYPES          = %w(application/octet-stream).freeze
  DOCUMENT_MIME_TYPES          = %w(application/pdf application/msword application/vnd.openxmlformats-officedocument.wordprocessingml.document application/vnd.openxmlformats-officedocument.spreadsheetml.sheet application/zip application/x-zip application/x-zip-compressed application/vnd.ms-office application/vnd.openxmlformats-officedocument.presentationml.presentation).freeze

  BLURHASH_OPTIONS = {
    x_comp: 4,
    y_comp: 4,
  }.freeze

  IMAGE_STYLES = {
    original: {
      pixels: 2_073_600, # 1920x1080px
      file_geometry_parser: FastGeometryParser,
    }.freeze,

    small: {
      pixels: 160_000, # 400x400px
      file_geometry_parser: FastGeometryParser,
      blurhash: BLURHASH_OPTIONS,
    }.freeze,
  }.freeze

  GIF_STYLES = {
    original: {
      pixels: 2_073_600, # 1920x1080px
      file_geometry_parser: FastGeometryParser,
    }.freeze,

    small: {
      pixels: 160_000, # 400x400px
      file_geometry_parser: FastGeometryParser,
      animated: true,
      format: 'GIF',
    }.freeze,
  }.freeze

  VIDEO_FORMAT = {
    format: 'mp4',
    content_type: 'video/mp4',
    convert_options: {
      output: {
        'loglevel' => 'fatal',
        'movflags' => 'faststart',
        'pix_fmt' => 'yuv420p',
        'vf' => 'scale=\'trunc(iw/2)*2:trunc(ih/2)*2\'',
        'vsync' => 'cfr',
        'c:v' => 'h264',
        'maxrate' => '1300K',
        'bufsize' => '1300K',
        'frames:v' => 60 * 60 * 3,
        'crf' => 18,
        'map_metadata' => '-1',
      }.freeze,
    }.freeze,
  }.freeze

  VIDEO_PASSTHROUGH_OPTIONS = {
    video_codecs: ['h264'].freeze,
    audio_codecs: ['aac', nil].freeze,
    colorspaces: ['yuv420p'].freeze,
    options: {
      format: 'mp4',
      convert_options: {
        output: {
          'loglevel' => 'fatal',
          'map_metadata' => '-1',
          'c:v' => 'copy',
          'c:a' => 'copy',
        }.freeze,
      }.freeze,
    }.freeze,
  }.freeze

  VIDEO_STYLES = {
    small: {
      convert_options: {
        output: {
          'loglevel' => 'fatal',
          vf: 'scale=\'min(400\, iw):min(400\, ih)\':force_original_aspect_ratio=decrease',
        }.freeze,
      }.freeze,
      format: 'png',
      time: 0,
      file_geometry_parser: FastGeometryParser,
      blurhash: BLURHASH_OPTIONS,
    }.freeze,
    # gif: {
    #   convert_options: {
    #     output: {
    #       'loglevel' => 'fatal',
    #       'vf' => 'fps=15,split[v1][v2]; [v1]palettegen=stats_mode=full [palette]; [v2][palette]paletteuse=dither=sierra2_4a',
    #     }.freeze,
    #     input: { 't' => 3, 'ss' => '0' },
    #   }.freeze,
    #   format: 'GIF',
    #   file_geometry_parser: FastGeometryParser,
    #   blurhash: BLURHASH_OPTIONS,
    # }.freeze,

    original: VIDEO_FORMAT.merge(passthrough_options: VIDEO_PASSTHROUGH_OPTIONS).freeze,
  }.freeze

  AUDIO_STYLES = {
    original: {
      format: 'mp3',
      content_type: 'audio/mpeg',
      convert_options: {
        output: {
          'loglevel' => 'fatal',
          'q:a' => 2,
        }.freeze,
      }.freeze,
    }.freeze,
  }.freeze

  VIDEO_CONVERTED_STYLES = {
    small: VIDEO_STYLES[:small].freeze,
    original: VIDEO_FORMAT.freeze,
  }.freeze

  THUMBNAIL_STYLES = {
    # original: GIF_STYLES[:small].freeze,
  }.freeze

  GLOBAL_CONVERT_OPTIONS = {
    all: '-quality 90 -strip +set modify-date +set create-date',
  }.freeze

  IMAGE_LIMIT = 50.megabytes
  VIDEO_LIMIT = 200.megabytes

  MAX_VIDEO_MATRIX_LIMIT = 2_304_000 # 1920x1200px
  MAX_VIDEO_FRAME_RATE   = 60

  belongs_to :account,          inverse_of: :media_attachments, optional: true
  belongs_to :status,           inverse_of: :media_attachments, optional: true
  belongs_to :scheduled_status, inverse_of: :media_attachments, optional: true

  belongs_to :status_media, class_name: 'Status', optional: true
  belongs_to :album, optional: true
  belongs_to :frame, optional: true
  belongs_to :sound, optional: true

  has_attached_file :overlay,
                    styles: THUMBNAIL_STYLES

  has_attached_file :file,
                    styles: ->(f) { file_styles f },
                    processors: ->(f) { file_processors f },
                    convert_options: GLOBAL_CONVERT_OPTIONS

  before_file_validate :set_type_and_extension
  # before_file_validate :check_video_dimensions

  validates_attachment_content_type :file, content_type: IMAGE_MIME_TYPES + VIDEO_MIME_TYPES + AUDIO_MIME_TYPES + MODEL_3D_MIME_TYPES + DOCUMENT_MIME_TYPES
  validates_attachment_size :file, less_than: ->(m) { m.larger_media_format? ? VIDEO_LIMIT : IMAGE_LIMIT }
  remotable_attachment :file, VIDEO_LIMIT, suppress_errors: false, download_on_assign: false, attribute_name: :remote_url

  has_attached_file :thumbnail,
                    styles: THUMBNAIL_STYLES,
                    processors: [:lazy_thumbnail, :blurhash_transcoder, :color_extractor],
                    convert_options: GLOBAL_CONVERT_OPTIONS

  validates_attachment_content_type :thumbnail, content_type: IMAGE_MIME_TYPES
  validates_attachment_content_type :overlay, content_type: IMAGE_MIME_TYPES

  before_post_process :skip_on_create

  def skip_on_create
    !MODEL_3D_FILE_EXTENSIONS.include?(File.extname(file_file_name)) && !DOCUMENT_FILE_EXTENSIONS.include?(File.extname(file_file_name))
  end

  validates_attachment_size :thumbnail, less_than: IMAGE_LIMIT
  remotable_attachment :thumbnail, IMAGE_LIMIT, suppress_errors: true, download_on_assign: false

  validates :account, presence: true
  validates :description, length: { maximum: MAX_DESCRIPTION_LENGTH }, if: :local?
  validates :file, presence: true, if: :local?
  validates :thumbnail, absence: true, if: -> { local? && !audio_or_video? && !document? }

  scope :attached,   -> { where.not(status_id: nil).or(where.not(status_media_id: nil)).or(where.not(scheduled_status_id: nil)).or(where.not(show_url: nil)) }
  scope :unattached, -> {
                       where(status_id: nil, scheduled_status_id: nil, status_media_id: nil, show_url: nil)
                         .where.not(id: FeaturedAttachment.pluck(:media_attachment_id))
                         .where.not(id: CourseLessonAttachment.pluck(:attachment_id))
                         .where.not(id: ProductImageAttachment.pluck(:attachment_id))
                         .where.not(id: ProductVariant.pluck(:image_id))
                         .where.not(id: Product.pluck(:product_video_id))
                         .where.not(id: Product.pluck(:product_images_id))
                         .where.not(id: Music.pluck(:media_id))
                         .where.not(id: Songlist.pluck(:banner_id))
                         .where.not(id: Playlist.pluck(:banner_id))
                         .where(attachment_linked: false)
                     }
  scope :local,      -> { where(remote_url: '') }
  scope :remote,     -> { where.not(remote_url: '') }
  scope :cached,     -> { remote.where.not(file_file_name: nil) }

  scope :video_type,     -> { where(type: [1, 2]) }
  scope :image_type,     -> { where(type: 0) }

  # default_scope { order(id: :asc) }

  def local?
    remote_url.blank?
  end

  def not_processed?
    processing.present? && !processing_complete?
  end

  def needs_redownload?
    file.blank? && remote_url.present?
  end

  def larger_media_format?
    video? || gifv? || audio?
  end

  def audio_or_video?
    audio? || video?
  end

  def to_param
    shortcode.presence || id&.to_s
  end

  def focus=(point)
    return if point.blank?

    x, y = (point.is_a?(Enumerable) ? point : point.split(',')).map(&:to_f)

    meta = (file.instance_read(:meta) || {}).with_indifferent_access.slice(*META_KEYS)
    meta['focus'] = { 'x' => x, 'y' => y }

    file.instance_write(:meta, meta)
  end

  def focus
    x = file.meta&.dig('focus', 'x')
    y = file.meta&.dig('focus', 'y')

    return if x.nil? || y.nil?

    "#{x},#{y}"
  end

  attr_writer :delay_processing

  def delay_processing?
    @delay_processing
  end

  def delay_processing_for_attachment?(attachment_name)
    @delay_processing && attachment_name == :file
  end

  after_commit :enqueue_processing, on: :create
  after_commit :reset_parent_cache, on: :update

  before_create :prepare_description, unless: :local?
  before_create :set_unknown_type
  before_file_validate :set_processing
  before_save :set_meta_remote_url
  before_destroy :destroy_pt_emso_vn

  after_post_process :set_meta

  class << self
    def supported_mime_types
      IMAGE_MIME_TYPES + VIDEO_MIME_TYPES + AUDIO_MIME_TYPES + DOCUMENT_MIME_TYPES
    end

    def supported_file_extensions
      IMAGE_FILE_EXTENSIONS + DOCUMENT_FILE_EXTENSIONS + VIDEO_FILE_EXTENSIONS + AUDIO_FILE_EXTENSIONS
    end

    private

    def file_styles(attachment)
      if attachment.instance.file_content_type == 'image/gif' || VIDEO_CONVERTIBLE_MIME_TYPES.include?(attachment.instance.file_content_type)
        VIDEO_CONVERTED_STYLES
      elsif IMAGE_MIME_TYPES.include?(attachment.instance.file_content_type)
        IMAGE_STYLES
      elsif VIDEO_MIME_TYPES.include?(attachment.instance.file_content_type)
        VIDEO_STYLES
      else
        AUDIO_STYLES
      end
    end

    def file_processors(instance)
      if instance.file_content_type == 'image/gif'
        [:gif_transcoder]
      elsif VIDEO_MIME_TYPES.include?(instance.file_content_type)
        [:overlay_processor, :transcoder]
      elsif AUDIO_MIME_TYPES.include?(instance.file_content_type)
        [:image_extractor, :transcoder, :type_corrector]
      else
        [:lazy_thumbnail]
      end
    end
  end

  private

  def destroy_pt_emso_vn
    if video_id.present?
      DestroyVideoWorker.perform_async(video_id)
    end
  end

  def set_unknown_type
    self.type = :unknown if file.blank? && !type_changed?
  end

  def prepare_description
    self.description = description.strip[0...MAX_DESCRIPTION_LENGTH] unless description.nil?
  end

  def set_type_and_extension
    self.type = begin
      if VIDEO_MIME_TYPES.include?(file_content_type)
        :video
      elsif AUDIO_MIME_TYPES.include?(file_content_type)
        :audio
      elsif IMAGE_MIME_TYPES.include?(file_content_type)
        :image
      elsif DOCUMENT_MIME_TYPES.include?(file_content_type)
        :document
      else
        :model_3d
      end
    end
  end

  def set_processing
    self.processing = delay_processing? ? :queued : :complete
  end

  def check_video_dimensions
    # self.thumbnail = generate_preview_document if type == 'document'
    return unless (video? || gifv?) && file.queued_for_write[:original].present?

    movie = ffmpeg_data(file.queued_for_write[:original].path)

    return unless movie.valid?

    raise Mastodon::StreamValidationError, 'Video has no video stream' if movie.width.nil? || movie.frame_rate.nil?
    raise Mastodon::DimensionsValidationError, "#{movie.width}x#{movie.height} videos are not supported" if movie.width * movie.height > MAX_VIDEO_MATRIX_LIMIT
    raise Mastodon::DimensionsValidationError, "#{movie.frame_rate.floor}fps videos are not supported" if movie.frame_rate.floor > MAX_VIDEO_FRAME_RATE
  end

  def set_meta_remote_url
    if !video_id.nil? && !thumbnail_remote_url.nil?
      endpoint = ENV['PEERTUBE_LOCAL']
      folder = ENV['PEERTUBE_FOLDER_PREVIEW']
      file = RemoteFile.new(endpoint + folder + thumbnail_remote_url)
      meta = {}
      meta[:original] = image_geometry(file)
      meta[:original][:duration] = file_meta['original']['duration']
      meta[:small] = image_geometry(file)
      self.file_meta = meta
    end
  end

  def set_meta
    file.instance_write :meta, populate_meta if type != 'model_3d' || type != 'document'
  end

  def populate_meta
    meta = (file.instance_read(:meta) || {}).with_indifferent_access.slice(*META_KEYS)

    file.queued_for_write.each do |style, file|
      meta[style] = style == :small || image? ? image_geometry(file) : video_metadata(file)
    end

    meta[:small] = image_geometry(thumbnail.queued_for_write[:original]) if thumbnail.queued_for_write.key?(:original)

    meta
  end

  def image_geometry(file)
    width, height = FastImage.size(file.path)
    img = MiniMagick::Image.open(file.path)
    # if height > width
    meta = img.data

    if meta['channelStatistics']['gray']
      gray = meta['channelStatistics']['gray']['mean'].to_i.to_s(16)
      if gray.length == 1
        gray = "0#{gray}"
      end
      average_color = "#0000#{gray}"
    elsif meta['channelStatistics']['red'] && meta['channelStatistics']['green'] && meta['channelStatistics']['blue']
      red = meta['channelStatistics']['red']['mean'].to_i.to_s(16)
      green = meta['channelStatistics']['green']['mean'].to_i.to_s(16)
      blue = meta['channelStatistics']['blue']['mean'].to_i.to_s(16)

      if red.length == 1
        red = "0#{red}"
      end

      if green.length == 1
        green = "0#{green}"
      end

      if blue.length == 1
        blue = "0#{blue}"
      end

      average_color = '#' + red + green + blue
    end
    # else
    #   average_color = nil
    # end

    return {} if width.nil?
    {
      width:  width,
      height: height,
      size: "#{width}x#{height}",
      aspect: width.to_f / height,
      average_color: average_color,
    }
  end

  def video_metadata(file)
    movie = ffmpeg_data(file.path)

    return {} unless movie.valid?

    {
      width: movie.width,
      height: movie.height,
      frame_rate: movie.frame_rate,
      duration: movie.duration,
      bitrate: movie.bitrate,
    }.compact
  end

  # We call this method about 3 different times on potentially different
  # paths but ultimately the same file, so it makes sense to memoize the
  # result while disregarding the path
  def ffmpeg_data(path = nil)
    @ffmpeg_data ||= VideoMetadataExtractor.new(path)
  end

  def enqueue_processing
    PostProcessMediaWorker.perform_async(id) if delay_processing?
  end

  def reset_parent_cache
    Rails.cache.delete("statuses/#{status_id}") if status_id.present?
  end

  # def increment_counter_caches
  #   album&.increment!(:media_count) if status_media
  # end

  def decrement_counter_caches
    album&.decrement!(:media_count)
  end

  def remove_status_media
    StatusQuestion.where(status_id: status_media_id).destroy_all
    StatusTarget.where(status_id: status_media_id).destroy_all
    status_media&.delete
  end

  def update_show_url
    if show_url
      image_check_extension = IMAGE_FILE_EXTENSIONS.filter { |k| show_url.include? k }
      video_check_extension = VIDEO_FILE_EXTENSIONS.filter { |k| show_url.include? k }
      document_check_extension = DOCUMENT_FILE_EXTENSIONS.filter { |k| show_url.include? k }
      if image_check_extension.blank? && video_check_extension.blank? && document_check_extension.blank?
        file = account.media_attachments.create!(file: show_url)

        temp_show_url = if file.not_processed?
                          nil
                        elsif file.needs_redownload?
                          media_proxy_url(file.id, :original)
                        else
                          full_asset_url(file.file.url(:original))
                        end

        # if status && %w(account_avatar page_avatar).include?(status.post_type)
        #   img = MiniMagick::Image.open(file.file.path)
        #   img.resize '160x160!'
        #   img.quality '60'
        #   img.write file.file.path
        # end

        self.show_url = temp_show_url
        file.update_columns(show_url: temp_show_url)
      end
    end
  end

  def generate_preview_document
    pyfrom 'preview_generator', import: 'manager'
    cache_path = '/tmp'
    preview_generator = manager.PreviewManager.new(cache_path, create_folder = true)

    path_to_preview_image = preview_generator.get_jpeg_preview(file.queued_for_write[:original].path)
    File.new(path_to_preview_image)
  end
end

class RemoteFile
  def initialize(path)
    @path = path
  end

  attr_reader :path
end
