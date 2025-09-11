# frozen_string_literal: true

module SeriesBannerImage
  extend ActiveSupport::Concern
  
  LIMIT            = 20.megabytes
  IMAGE_MIME_TYPES = ['image/jpeg', 'image/png', 'image/gif', 'image/webp'].freeze

  class_methods do
    def banner_styles(file)
      styles = { original: { geometry: '1200x475#', file_geometry_parser: FastGeometryParser } }
      styles[:static] = { geometry: '1200x475#', format: 'png', convert_options: '-coalesce', file_geometry_parser: FastGeometryParser } if file.content_type == 'image/gif'
      styles
    end

    private :banner_styles
  end

  included do
    has_attached_file :banner, styles: ->(f) { banner_styles(f) }, convert_options: { all: '-strip' }, processors: [:lazy_thumbnail]
    validates_attachment_content_type :banner, content_type: IMAGE_MIME_TYPES
    validates_attachment_size :banner, less_than: LIMIT
    remotable_attachment :banner, LIMIT
  end

  def banner_original_url
    banner.url(:original)
  end

  def banner_static_url
    banner_content_type == 'image/gif' ? banner.url(:static) : banner_original_url
  end
end
