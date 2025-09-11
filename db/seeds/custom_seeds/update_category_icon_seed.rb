# Category.find_by(text: 'Ẩm thực').update(icon: 'https://s3.hn-1.cloud.cmctelecom.vn/sn-web/categories/am-thuc.png')
project_categories = [
    "Music Video",
    "Phim điện ảnh",
    "Phim ngắn",
    "Tiểu thuyết",
    "Truyện ngắn",
    "Triển lãm",
    "Games",
    "Dự án Công nghệ",
    "Thời trang",
    "Dự án Nghệ thuật",
    "Start Up",
    "Ẩm thực",
    "Truyện tranh",
    "Công nghệ",
    "Thiết kế",
    "Xây dựng",
    "Dự án sản xuất",
    "Dự án xã hội",
    "Sự kiện ra mắt",
    "Dự án khác"
]
project_categories.each do |category|
    Category.find_by(text: category).update(icon: "https://s3.hn-1.cloud.cmctelecom.vn/sn-web/categories/#{category.parameterize}.png")
end
