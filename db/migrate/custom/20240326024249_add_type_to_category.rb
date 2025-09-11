class AddTypeToCategory < ActiveRecord::Migration[7.0]
  def up
    add_column :categories, :category_type, :string
    project_categories = ["Music Video", "Phim điện ảnh", "Phim ngắn", "Tiểu thuyết", "Truyện ngắn", "Triển lãm", "Games", "Dự án Công nghệ", "Thời trang", "Dự án Nghệ thuật", "Start Up", "Ẩm thực", "Truyện tranh", "Công nghệ", "Thiết kế", "Xây dựng", "Dự án sản xuất", "Dự án xã hội", "Sự kiện ra mắt", "Dự án khác"]
    project_categories.each do |category|
      Category.create!(:text => category, :category_type => 'project')
    end
  end

  def down
    safety_assured {remove_column :categories, :category_type}
  end
end
