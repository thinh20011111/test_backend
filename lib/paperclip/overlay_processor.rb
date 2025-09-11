module Paperclip
    class OverlayProcessor <  Paperclip::Processor
      include RoutingHelper
      def initialize(file, options = {}, attachment = nil)
        super
        @file = file
        @instance = attachment.instance
        @options = options
        @current_format = File.extname(@file.path)
        @basename = File.basename(@file.path, @current_format)
      end
  
      def make
        sound_path = nil
        overlay_path = nil
        if @instance.sound_id
          media = @instance.sound.media
          sound_path = Tempfile.new(['sound-', File.extname(media.file_file_name)]).path
          media.file.copy_to_local_file(:original, sound_path)
        end
        if @instance.overlay.present?
          overlay_path = full_asset_url(@instance.overlay.url(:original))
        end
      
        target = Tempfile.new([@basename, '.mp4'])
        target.binmode

        if overlay_path && sound_path
          command = <<-CMD
            ffmpeg -i #{fromfile.path} -i #{overlay_path} -i #{sound_path} \
            -filter_complex "[0:v][1:v]overlay[outv]" -map "[outv]" \
            -c:a aac -map 2:a \
            -to $(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 #{fromfile.path}) -y #{target.path}
          CMD
        elsif overlay_path && sound_path.nil?
          command = <<-CMD
            ffmpeg -i #{fromfile.path} -i #{overlay_path} -filter_complex "overlay=0:0" -codec:a copy -q:v 10 -q:a 10 -c:v libx264 -preset fast -crf 28 -y  #{target.path}
          CMD
        elsif overlay_path.nil? && sound_path
          command = <<-CMD
            ffmpeg -i #{fromfile.path} -i #{sound_path} -c:v copy -c:a aac -map 0:v -map 1:a -to $(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 #{fromfile.path}) -y #{target.path}
          CMD
        else
          return @file
        end
      
       
        success = Paperclip.run(command)
  
        unless success
          raise PaperclipError, "Error processing overlay for #{@basename}"
        end
  
        target
      end
  
      private
  
      def fromfile
        @file
      end
    end
  end