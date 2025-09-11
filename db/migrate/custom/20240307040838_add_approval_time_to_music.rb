class AddApprovalTimeToMusic < ActiveRecord::Migration[6.1]
  def up
    add_column :musics, :approval_time, :datetime
    Music.where(status: 'approved').find_in_batches do |musics|
      musics.each do |music|
        music.update(approval_time: music.updated_at)
      end
    end
    Music.where(status: 'approved', approval_time: nil).update_all(approval_time: Time.zone.now)
  end

  def down
    safety_assured {remove_column :musics, :approval_time}
  end
end
