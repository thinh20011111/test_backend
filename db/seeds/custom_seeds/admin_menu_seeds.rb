menus = [
  {
    name: 'Báo cáo vi phạm',
    code: 'bao-cao-vi-pham'
  },
  {
    name: 'Học tập',
    code: 'hoc-tap'
  },
  {
    name: 'Tuyển dụng',
    code: 'tuyen-dung'
  },
  {
    name: 'Sự kiện',
    code: 'su-kien'
  },
  {
    name: 'Gọi vốn',
    code: 'goi-von'
  },
  {
    name: 'Âm nhạc',
    code: 'am-nhac'
  },
  {
    name: 'Sản phẩm MKP',
    code: 'san-pham-mkp'
  },
  {
    name: 'Đơn hàng MKP',
    code: 'don-hang-mkp'
  },
  {
    name: 'Tài chính MKP',
    code: 'tai-chinh-mkp'
  },
  {
    name: 'Marketing MKP',
    code: 'marketing-mkp'
  },
  {
    name: 'Quản lý bài viết',
    code: 'quan-ly-bai-viet'
  },
  {
    name: 'Bật kiếm tiền',
    code: 'bat-kiem-tien'
  },
  {
    name: 'Xác minh',
    code: 'xac-minh'
  },
  {
    name: 'Khiếu nại',
    code: 'khieu-nai'
  },
  {
    name: 'Đóng góp ý kiến và báo lỗi',
    code: 'dong-gop-y-kien-va-bao-loi'
  },
  {
    name: 'Tài khoản quảng cáo',
    code: 'tai-khoan-quang-cao'
  },
  {
    name: 'Đối soát tài chính',
    code: 'doi-soat-tai-chinh'
  },
  {
    name: 'Quản lý nhân sự',
    code: 'quan-ly-nhan-su'
  },
]

Admin::AdminMenu.destroy_all
menus.each do |menu|
  Admin::AdminMenu.create!(
    name: menu[:name],
    code: menu[:code],
  )
end

puts "Đã tạo xong menu."