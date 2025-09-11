class AddSomeFieldToShortCut < ActiveRecord::Migration[6.1]
  def up
    add_column :shortcuts, :entity_id, :bigint
    add_column :shortcuts, :entity_type, :string
    add_column :shortcuts, :status, :string
    change_column_default :shortcuts, :status, :auto
    Shortcut.update_all(:status => :auto)

    safety_assured {remove_column :shortcuts, :url}
    safety_assured {remove_column :shortcuts, :icon}
    safety_assured {remove_column :shortcuts, :name}

    
  end

  def down
    remove_column :shortcuts, :entity_id
    remove_column :shortcuts, :entity_type
    remove_column :shortcuts, :status
    
    add_column :shortcuts, :url, :string
    add_column :shortcuts, :icon, :string
    add_column :shortcuts, :name, :string
  end
end
