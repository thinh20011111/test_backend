class ConvertGeometryToJson < ActiveRecord::Migration[7.0]

    disable_ddl_transaction!
  
    def up
      # Thêm cột tạm thời `location_temp` với kiểu jsonb
      add_column :accounts, :location_temp, :jsonb
  
      # Sao chép dữ liệu từ cột `location` (geometry) sang `location_temp` (jsonb)
      say_with_time "Backfilling location_temp with GeoJSON data" do
        Account.where.not(location: nil).find_each do |user|
          location_geojson = Account.connection.select_value("
            SELECT ST_AsGeoJSON(location) FROM accounts WHERE id = #{user.id}
          ")
          user.update_column(:location_temp, JSON.parse(location_geojson))
        end
      end
  
      # Đổi tên cột `location` thành `location_old` và `location_temp` thành `location`
      # 
      safety_assured { remove_column :accounts, :location }
      add_column :accounts, :location, :jsonb
      Account.update_all(
        "location = location_temp"
      )
      safety_assured { remove_column :accounts, :location_temp }

      safety_assured { remove_column :courses, :location }
      add_column :courses, :location, :jsonb

      safety_assured { remove_column :delivery_addresses, :location }
      add_column :delivery_addresses, :location, :jsonb

      safety_assured { remove_column :events, :location }
      add_column :events, :location, :jsonb

      add_column :pages, :location_temp, :jsonb
      Page.where.not(location: nil).find_each do |page|
        location_geojson = Page.connection.select_value("
          SELECT ST_AsGeoJSON(location) FROM pages WHERE id = #{page.id}
        ")
        page.update_column(:location_temp, JSON.parse(location_geojson))
      end

      safety_assured { remove_column :pages, :location }
      add_column :pages, :location, :jsonb
      Page.update_all(
        "location = location_temp"
      )
      safety_assured { remove_column :pages, :location_temp }


      add_column :places, :location_temp, :jsonb
      add_column :places, :northeast_temp, :jsonb
      add_column :places, :southwest_temp, :jsonb
      Place.where.not(location: nil).find_each do |place|
        location_geojson = Place.connection.select_value("
          SELECT ST_AsGeoJSON(location) FROM places WHERE id = #{place.id}
        ")
        place.update_column(:location_temp, JSON.parse(location_geojson))

        northeast_geojson = Place.connection.select_value("
          SELECT ST_AsGeoJSON(northeast) FROM places WHERE id = #{place.id}
        ")
        place.update_column(:northeast_temp, JSON.parse(northeast_geojson))

        southwest_geojson = Place.connection.select_value("
          SELECT ST_AsGeoJSON(southwest) FROM places WHERE id = #{place.id}
        ")
        place.update_column(:southwest_temp, JSON.parse(southwest_geojson))
      end

      safety_assured { remove_column :places, :location }
      add_column :places, :location, :jsonb

      safety_assured { remove_column :places, :northeast }
      add_column :places, :northeast, :jsonb

      safety_assured { remove_column :places, :southwest }
      add_column :places, :southwest, :jsonb

      Place.update_all(
        "location = location_temp, northeast = northeast_temp, southwest = southwest_temp"
      )
      safety_assured { remove_column :places, :location_temp }
      safety_assured { remove_column :places, :northeast_temp }
      safety_assured { remove_column :places, :southwest_temp }

      safety_assured { remove_column :projects, :location }
      add_column :projects, :location, :jsonb

      add_column :provinces, :location_temp, :jsonb
      add_column :provinces, :center_point_temp, :jsonb
   
      Province.where.not(geometry: nil).find_each do |province|
        location_geojson = Province.connection.select_value("
          SELECT ST_AsGeoJSON(geometry) FROM provinces WHERE id = #{province.id}
        ")
        province.update_column(:location_temp, JSON.parse(location_geojson) )

        center_point_geojson = Province.connection.select_value("
          SELECT ST_AsGeoJSON(center_point) FROM provinces WHERE id = #{province.id}
        ")
        point = RGeo::GeoJSON.decode(JSON.parse(center_point_geojson))
        province.update_column(:center_point_temp, { 'lat': point.y, 'lng': point.x })

      end
      safety_assured { remove_column :provinces, :geometry }
      add_column :provinces, :geometry, :jsonb

      safety_assured { remove_column :provinces, :center_point }
      add_column :provinces, :center_point, :jsonb
      Province.update_all(
        "geometry = location_temp, center_point = center_point_temp"
      )
      safety_assured { remove_column :provinces, :location_temp }
      safety_assured { remove_column :provinces, :center_point_temp }
      
      safety_assured { remove_column :recruits, :location }
      add_column :recruits, :location, :jsonb
      
      safety_assured { remove_column :products, :location }
      add_column :products, :location, :jsonb
    end
  
    def down
      # Khôi phục lại cột geometry nếu cần thiết
      # safety_assured { remove_column :accounts, :location }
      # add_column :accounts, :location, :geometry

      # safety_assured { remove_column :courses, :location }
      # add_column :courses, :location, :geometry

      # safety_assured { remove_column :delivery_addresses, :location }
      # add_column :delivery_addresses, :location, :geometry

      # safety_assured { remove_column :events, :location }
      # add_column :events, :location, :geometry

      # safety_assured { remove_column :pages, :location }
      # add_column :pages, :location, :geometry

      # safety_assured { remove_column :places, :location }
      # add_column :places, :location, :geometry

      # safety_assured { remove_column :places, :location }
      # add_column :places, :northeast, :geometry

      # safety_assured { remove_column :places, :location }
      # add_column :places, :southwest, :geometry

    end
  
end
