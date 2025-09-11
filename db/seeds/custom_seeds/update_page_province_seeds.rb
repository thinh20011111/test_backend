
pages_title = [
  "An Giang",
  "Bắc Giang",
  "Bến Tre",
  "Kon Tum",
  "Lâm Đồng",
  "Tiền Giang",
]

list_title = [
  "An Giang",
  "Bắc Giang",
  "Bắc Kạn",
  "Bạc Liêu",
  "Bắc Ninh",
  "Bà Rịa - Vũng Tàu",
  "Bến Tre",
  "Bình Định",
  "Bình Dương",
  "Bình Phước",
  "Bình Thuận",
  "Cà Mau",
  "Cần Thơ",
  "Cao Bằng",
  "Đắk Lắk",
  "Đắk Nông",
  "Đà Nẵng",
  "Điện Biên",
  "Đồng Nai",
  "Đồng Tháp",
  "Gia Lai",
  "Hà Giang",
  "Hải Dương",
  "Hải Phòng",
  "Hà Nam",
  "Hà Nội",
  "Hà Tĩnh",
  "Hậu Giang",
  "Hòa Bình",
  "Hồ Chí Minh",
  "Hưng Yên",
  "Khánh Hòa",
  "Kiên Giang",
  "Kon Tum",
  "Lai Châu",
  "Lâm Đồng",
  "Lạng Sơn",
  "Lào Cai",
  "Long An",
  "Nam Định",
  "Nghệ An",
  "Ninh Bình",
  "Ninh Thuận",
  "Phú Thọ",
  "Phú Yên",
  "Quảng Bình",
  "Quảng Nam",
  "Quảng Ngãi",
  "Quảng Ninh",
  "Quảng Trị",
  "Sóc Trăng",
  "Sơn La",
  "Tây Ninh",
  "Thái Bình",
  "Thái Nguyên",
  "Thanh Hóa",
  "Thừa Thiên - Huế",
  "Tiền Giang",
  "Trà Vinh",
  "Tuyên Quang",
  "Vĩnh Long",
  "Vĩnh Phúc",
  "Yên Bái"
]

page_category = PageCategory.find_by(id: 3435)
pages_title.each do |page_title|
  page = Page.find_by(title: page_title)
  if page.present?
    page.update(page_categories: [page_category])
  else
    Page.where(title: page_title).first_or_create!(country_code: 'VN', state: page_title, city: page_title, page_categories: [page_category])
  end
end

pages = Page.includes(:page_categories).where(page_categories: { id: 3435 }).all.reorder(title: :asc)
pages&.update_all(address: nil)
pages&.each do |page|
  tmp = 0
  pages.update!(title: list_title[tmp])
  tmp ++
end