class UpdateCommentIdToSnowflake < ActiveRecord::Migration[7.0]
  def up
    # Định nghĩa hàm tạo ID theo timestamp
    Mastodon::Snowflake.define_timestamp_id
    safety_assured do
    # Cập nhật cột id của bảng comments để sử dụng timestamp-based IDs
      execute <<~SQL
        ALTER TABLE comments
        ALTER COLUMN id
        SET DEFAULT timestamp_id('comments')
      SQL
    end

    # Đảm bảo sequence ID tồn tại
    Mastodon::Snowflake.ensure_id_sequences_exist
  end

  def down
    # Khôi phục sequence ID về giá trị tối đa hiện có
    # safety_assured do
    #   execute <<~SQL
    #     LOCK TABLE comments IN ACCESS EXCLUSIVE MODE;
    #     SELECT setval('comments_id_seq', (SELECT MAX(id) FROM comments));
    #     ALTER TABLE comments
    #     ALTER COLUMN id
    #     SET DEFAULT nextval('comments_id_seq');
    #   SQL
    # end
  end
end
