class ChangeQuestionTextToGroupMemberQuestion < ActiveRecord::Migration[6.1]
  def change
    change_column :group_member_answers, :answer, :text, array: true,default: [], using: "(string_to_array(answer, ','))"
    # change_column_default :group_member_answers, :answer, []
    # GroupMemberAnswer.update_all(:answer => [])
  end
end
