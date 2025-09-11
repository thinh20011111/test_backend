class UpdateCommentAttachmentToSnowflake < ActiveRecord::Migration[7.0]
  def up
    # Định nghĩa hàm tạo ID theo timestamp
    Mastodon::Snowflake.define_timestamp_id
    safety_assured do
    # Cập nhật cột id của bảng comment_attachments để sử dụng timestamp-based IDs
      execute <<~SQL
        ALTER TABLE comment_attachments
        ALTER COLUMN id
        SET DEFAULT timestamp_id('comment_attachments')
      SQL
    end

    # Đảm bảo sequence ID tồn tại
    Mastodon::Snowflake.ensure_id_sequences_exist
  end

  def down
    # Khôi phục sequence ID về giá trị tối đa hiện có
    # safety_assured do
    #   execute <<~SQL
    #     LOCK TABLE comment_attachments IN ACCESS EXCLUSIVE MODE;
    #     SELECT setval('comment_attachments_id_seq', (SELECT MAX(id) FROM comment_attachments));
    #     ALTER TABLE comment_attachments
    #     ALTER COLUMN id
    #     SET DEFAULT nextval('comment_attachments_id_seq');
    #   SQL
    # end
  end
end
