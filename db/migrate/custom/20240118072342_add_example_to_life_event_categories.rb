class AddExampleToLifeEventCategories < ActiveRecord::Migration[6.1]
  def change
    add_column :life_event_categories, :example, :string
    
    life_event_category_1 = LifeEventCategory.find_by(code: 'home_and_living')
    life_event_category_1.update(example: 'Ví dụ: bạn cùng phòng mới, cải tạo nhà cửa, nhà mới, xe hơi mới')
    life_event_category_2 = LifeEventCategory.find_by(code: 'moi_quan_he')
    life_event_category_2.update(example: 'Ví dụ: mốc thời gian chung, chuyến du lịch đầu tiên hoặc khi về chung một nhà')
    life_event_category_3 = LifeEventCategory.find_by(code: 'work')
    life_event_category_3.update(example: 'Ví dụ: thành tích, hoạt động tình nguyện, kỹ năng hoặc bằng cấp mới')
    life_event_category_4 = LifeEventCategory.find_by(code: 'tuong_nho')
    life_event_category_4.update(example: 'Ví dụ: nhớ về một người bạn, chúc mừng cuộc sống, tưởng nhớ...')
    life_event_category_5 = LifeEventCategory.find_by(code: 'dau_moc_thanh_tuu')
    life_event_category_5.update(example: 'Ví dụ: sự kiện văn hóa, sự kiện tôn giáo, thành tích, ngày sinh nhật đầu tiên hoặc tròn bao nhiêu tuổi')
    life_event_category_6 = LifeEventCategory.find_by(code: 'suc_khoe_the_chat_tinh_than')
    life_event_category_6.update(example: 'Ví dụ: thói quen mới, cập nhật tình hình sức khỏe, sự kiện rèn luyện hoặc thể thao')
    life_event_category_7 = LifeEventCategory.find_by(code: 'so_thich_hoat_dong')
    life_event_category_7.update(example: 'Ví dụ: buổi hòa nhạc, sự kiện, sở thích hoặc hoạt động xã hội mới')
    life_event_category_8 = LifeEventCategory.find_by(code: 'du_lich')
    life_event_category_8.update(example: 'Ví dụ: du lịch, chuyến đi phượt hoặc chuyến bay đầu tiên')
    life_event_category_9 = LifeEventCategory.find_by(code: 'gia_dinh')
    life_event_category_9.update(example: 'Ví dụ: thành viên mới trong gia đình, gia đình đoàn tụ, sự kiện trong gia đình hoặc nuôi thú cưng')
    life_event_category_10 = LifeEventCategory.find_by(code: 'hoc_van')
    life_event_category_10.update(example: 'Ví dụ: thành tích, kỹ năng mới hoặc tham gia hội nhóm nào đó')

  end
end
