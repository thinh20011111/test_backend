class ChangeIdPage < ActiveRecord::Migration[6.1]
  def up
    # Prepare the function we will use to generate IDs.
    Mastodon::Snowflake.define_timestamp_id

    # Set up the pages.id column to use our timestamp-based IDs.
    ActiveRecord::Base.connection.execute(<<~SQL)
      ALTER TABLE pages
      ALTER COLUMN id
      SET DEFAULT timestamp_id('pages')
    SQL

    # Make sure we have a sequence to use.
    Mastodon::Snowflake.ensure_id_sequences_exist
  end

  def down
    # Revert the column to the old method of just using the sequence
    # value for new IDs. Set the current ID sequence to the maximum
    # existing ID, such that the next sequence will be one higher.

    # We lock the table during this so that the ID won't get clobbered,
    # but ID is indexed, so this should be a fast operation.
    ActiveRecord::Base.connection.execute(<<~SQL)
      LOCK pages;
      SELECT setval('pages_id_seq', (SELECT MAX(id) FROM pages));
      ALTER TABLE pages
        ALTER COLUMN id
        SET DEFAULT nextval('pages_id_seq');
    SQL
  end
end
