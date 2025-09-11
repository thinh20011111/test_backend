

provinces = [
    {
        "province_id": 206,
        "province_name": "Bà Rịa - Vũng Tàu",
        "country_id": 1,
        "province_code": "64",
        "name_extension": [
            "Bà Rịa - Vũng Tàu",
            "Bà Rịa -Vũng Tàu",
            "Tỉnh Bà Rịa - Vũng Tàu",
            "T.Bà Rịa - Vũng Tàu",
            "T Bà Rịa - Vũng Tàu",
            "Bà Rịa Vũng Tàu",
            "bariavungtau",
            "vungtau",
            "Bà Rịa-Vũng Tàu",
            "bà rịa-vũng tàu"
        ],
        "is_enable": 1,
        "region_id": 4,
        "region_cpn": 1,
        "can_update_cod": false,
        "status": 1,
    },
    {
        "province_id": 220,
        "province_name": "Cần Thơ",
        "country_id": 1,
        "province_code": "710",
        "name_extension": [
            "Cần Thơ",
            "TP.Cần Thơ",
            "TP. Cần Thơ",
            "TP Cần Thơ",
            "Thành phố Cần Thơ",
            "cantho"
        ],
        "is_enable": 1,
        "region_id": 4,
        "region_cpn": 1,
        "can_update_cod": false,
        "status": 1
    },
    {
        "province_id": 219,
        "province_name": "Kiên Giang",
        "country_id": 1,
        "province_code": "77",
        "name_extension": [
            "Kiên Giang",
            "Kien Giang",
            "Tỉnh Kiên Giang",
            "T.Kiên Giang",
            "T Kiên Giang",
            "kiengiang"
        ],
        "is_enable": 1,
        "region_id": 4,
        "region_cpn": 2,
        "can_update_cod": false,
        "status": 1
    },
    {
        "province_id": 237,
        "province_name": "Quảng Bình",
        "country_id": 1,
        "province_code": "52",
        "name_extension": [
            "Quảng Bình",
            "Tỉnh Quảng Bình",
            "T.Quảng Bình",
            "T Quảng Bình",
            "quangbinh"
        ],
        "is_enable": 1,
        "region_id": 5,
        "region_cpn": 3,
        "can_update_cod": false,
        "status": 1
    },
    {
        "province_id": 202,
        "province_name": "Hồ Chí Minh",
        "country_id": 1,
        "province_code": "8",
        "name_extension": [
            "Hồ Chí Minh",
            "TP.Hồ Chí Minh",
            "TP. Hồ Chí Minh",
            "TP Hồ Chí Minh",
            "Thành phố Hồ Chí Minh",
            "HCM",
            "hochiminh",
            "saigon",
            "sg",
            "Ho Chi Minh",
            "ho chi minh"
        ],
        "is_enable": 1,
        "region_id": 1,
        "region_cpn": 6,
        "can_update_cod": false,
        "status": 1,
    },
    {
        "province_id": 223,
        "province_name": "Thừa Thiên - Huế",
        "country_id": 1,
        "province_code": "54",
        "name_extension": [
            "Thừa Thiên Huế",
            "Thừa Thiên - Huế",
            "Tỉnh Thừa Thiên - Huế",
            "T.Thừa Thiên - Huế",
            "T Thừa Thiên - Huế",
            "hue",
            "thuathienhue"
        ],
        "is_enable": 1,
        "region_id": 5,
        "region_cpn": 3,
        "can_update_cod": false,
        "status": 1
    },
    {
        "province_id": 210,
        "province_name": "Đắk Lắk",
        "country_id": 1,
        "province_code": "500",
        "name_extension": [
            "Đắk Lắk",
            "Tỉnh Đắk Lắk",
            "T.Đắk Lắk",
            "T Đắk Lắk",
            "Đăk Lăk",
            "daklak",
            "daclac",
            "daklac",
            "daclak"
        ],
        "is_enable": 1,
        "region_id": 4,
        "region_cpn": 2,
        "can_update_cod": false,
        "status": 1,
    },
    {
        "province_id": 241,
        "province_name": "Đắk Nông",
        "country_id": 1,
        "province_code": "501",
        "name_extension": [
            "Đắk Nông",
            "Tỉnh Đắk Nông",
            "T.Đắk Nông",
            "T Đắk Nông",
            "Đăk Nông",
            "daknong",
            "dacnong",
            "dak nong"
        ],
        "is_enable": 1,
        "region_id": 4,
        "region_cpn": 2,
        "can_update_cod": false,
        "status": 1,
    }
]

provinces.each do |province|
  update_province = Province.find_by(name: province[:name_extension])
  if update_province
    update_province.update(province_id: province[:province_id],
                          name: province[:province_name],
                          province_name: province[:province_name],
                          country_id: province[:country_id],
                          province_code: province[:province_code],
                          name_extension: province[:name_extension],
                          is_enable: province[:is_enable],
                          region_id: province[:region_id],
                          region_cpn: province[:region_cpn],
                          can_update_cod: province[:can_update_cod],
                          status: province[:status])
  end
end