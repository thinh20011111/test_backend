
social_categories = [
    {
        "id": 1,
        "name": "Instagram",
        "icon": "https://s3.hn-1.cloud.cmctelecom.vn/sn-web/accounts/social/instagram.png",
    },
    {
        "id": 2,
        "name": "X",
        "icon": "https://s3.hn-1.cloud.cmctelecom.vn/sn-web/accounts/social/X.png",
        "url": "https://x.com"
    },
    {
        "id": 3,
        "name": "Snapchat",
        "icon": "https://s3.hn-1.cloud.cmctelecom.vn/sn-web/accounts/social/Group%20(1).png",
    },
    {
        "id": 4,
        "name": "Youtube",
        "icon": "https://s3.hn-1.cloud.cmctelecom.vn/sn-web/accounts/social/Vector%20(1).png",
    },
    {
        "id": 5,
        "name": "Tiktok",
        "icon": "https://s3.hn-1.cloud.cmctelecom.vn/sn-web/accounts/social/Group.png",
    },
    {
        "id": 6,
        "name": "Twitch",
        "icon": "https://s3.hn-1.cloud.cmctelecom.vn/sn-web/accounts/social/Twitch.jpg",
    },
    {
        "id": 7,
        "name": "Whatsapp",
        "icon": "https://s3.hn-1.cloud.cmctelecom.vn/sn-web/accounts/social/whatapp.png",
    },
    {
        "id": 8,
        "name": "Line",
        "icon": "https://s3.hn-1.cloud.cmctelecom.vn/sn-web/accounts/social/Vector%20(2).png",
    },
    {
        "id": 9,
        "name": "Wechat",
        "icon": "https://s3.hn-1.cloud.cmctelecom.vn/sn-web/accounts/social/Group%20(2).png",
    },
    {
        "id": 10,
        "name": "Soundcloud",
        "icon": "https://s3.hn-1.cloud.cmctelecom.vn/sn-web/accounts/social/Soundcloud.png",
    },
    {
        "id": 11,
        "name": "Spotify",
        "icon": "https://s3.hn-1.cloud.cmctelecom.vn/sn-web/accounts/social/Spotify.png",
    },
    {
        "id": 12,
        "name": "Skype",
        "icon": "https://s3.hn-1.cloud.cmctelecom.vn/sn-web/accounts/social/Skype.png",
    },
    {
        "id": 13,
        "name": "Github",
        "icon": "https://s3.hn-1.cloud.cmctelecom.vn/sn-web/accounts/social/Vector.png",
    }
]

social_categories.each do |social_data|
    social = SocialCategory.find_by(id: social_data[:id]) || SocialCategory.find_by(name: social_data[:name])
    if social
        social.update(icon: social_data[:icon])
    end
    if social_data[:name] == 'X'
        social.update(name: social_data[:name], url: social_data[:url])
    end
end