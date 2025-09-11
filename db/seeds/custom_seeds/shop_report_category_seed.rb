shop_report_categories = [
  'Người bán có đăng sản phẩm cấm',
  'Người dùng có dấu hiệu lừa đảo',
  'Người bán có đăng sản phẩm giả/nhái',
  'Người dùng phát tán tin nhắn/hình ảnh/video có nội dung không lịch sự',
  'Người dùng thực hiện giao dịch ngoài Emso',
  'Vi phạm quyền riêng tư',
  'Người dùng đăng tải nội dung/hình ảnh thô tục, phản cảm',
  'Khác'
]
ReportCategory.where(type_report: 'shop').destroy_all
shop_report_categories.each do |category|
    ReportCategory.create!(text: category, type_report: 'shop')
end
