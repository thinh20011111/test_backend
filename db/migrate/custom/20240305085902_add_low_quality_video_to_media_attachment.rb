class AddLowQualityVideoToMediaAttachment < ActiveRecord::Migration[6.1]
  def change
    add_column :media_attachments, :low_quality_video, :string
  end
end
