class ChangeDataTpyeJsonbInRecruitApply < ActiveRecord::Migration[6.1]
  def up
    safety_assured {remove_column :recruit_applies, :account_information, :json}
    add_column :recruit_applies, :account_information, :jsonb
    safety_assured {remove_column :account_resumes, :account_information, :json}
    add_column :account_resumes, :account_information, :jsonb
  end

  def down

  end
end
