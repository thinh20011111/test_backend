music_report_categories = ['Vi phạm bản quyền', 'Không phát được', 'Chất lượng kém', 'Thông tin chưa chính xác', 'Lời bài hát chưa chính xác', 'Lỗi khác']
ReportCategory.where(type_report: 'music').destroy_all
music_report_categories.each do |category|
    ReportCategory.create!(text: category, type_report: 'music')
end