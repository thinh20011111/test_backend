class Api::V1::StickersController < Api::BaseController
  PLACES_PER_PAGE = 50
  MOJITOK_ID = 'B6715621-98FC-4B0D-8180-B4BC7E082F15'
  MOJITOK_APP_TOKEN = '6D6VIqRwfzABNbq7RXAQf3lwKUWbUIKh'

  END_POINT = 'https://test.cloud.mojitok-api.com'
  include Authorization
  before_action :require_user!
  # before_action :generate_token, except: [:history_stickers]

  def categories
    url = "#{END_POINT}/tags/catalogue-category"
    # response = HTTP.headers('Mojitok-User-Access-Token' => Rails.cache.read('mojitok_token')).get(url)

    response = {
      "data": [
        {
          "id": 'cute_animals',
          "name": 'Cute Animals',
          "image": [{ url: 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/summer.png' }],
          "tag": 'cute',
          "bgColor": '#fff',
        },
        {
          "id": 'funny_memes',
          "name": 'Funny Memes',
          "image": [{ url: 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/message.png' }],
          "tag": 'funny',
          "bgColor": '#fff',
        },
        {
          "id": 'love_emotions',
          "name": 'Love & Emotions',
          "image": [{ url: 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/heart.png' }],
          "tag": 'love',
          "bgColor": '#fff',
        },
      ],
      "total": 3,
    }
    render json: response
  end

  def trendings
    # parameters = params.permit(:limit).to_h
    # cache_key = 'trending_sticker'
    # cached_response = Rails.cache.read(cache_key)
    # if cached_response.nil?
    #   url = "#{END_POINT}/stickers/trending"
    #   response = HTTP.headers('Mojitok-User-Access-Token' => Rails.cache.read('mojitok_token')).get(url, parameters)
    #   Rails.cache.write(cache_key, response.parse, expires_in: 1.day)
    #   render json: response.parse
    # else
    #   render json: cached_response
    # end
    data = [
      {
        "id": 'sticker_pusheen_happy_dance_001',
          "title": 'Happy Dance',
          "tags": %w(pusheen happy dance),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Happy Dance Sticker by Pusheen.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Pusheen Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_pusheen_food_hungry_cat_002',
          "title": 'Hungry Cat',
          "tags": %w(pusheen cat hungry),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_food/Hungry Cat Sticker by Pusheen.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Pusheen Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_headspace_happy_dance_003',
          "title": 'Happy Dance',
          "tags": %w(headspace happy dance),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/headspace/Happy Dance Sticker by Headspace.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Headspace Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_we_transfer_happy_004',
          "title": 'Happy Sticker',
          "tags": %w(we_transfer happy),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/we_transfer/Happy Sticker Sticker by WeTransfer.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'WeTransfer Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_lili_and_marc_happy_laugh_005',
          "title": 'Happy Laugh',
          "tags": %w(lili_and_marc happy laugh),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/lili_and_marc/Happy Laugh Sticker by Jin.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Jin Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_bird_jinzhan_bird_smile_006',
          "title": 'Bird Smile',
          "tags": %w(bird_jinzhan bird smile),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bird_jinzhan/Bird Smile Sticker by Jin.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Jin Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_dog_and_cat_jinzhan_happy_dog_007',
          "title": 'Happy Dog',
          "tags": %w(dog_and_cat_jinzhan happy dog),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/dog_and_cat_jinzhan/Happy Dog Sticker by Jin.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Jin Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_bunny_is_moving_bunny_kiss_008',
          "title": 'Bunny Kiss',
          "tags": %w(bunny_is_moving bunny kiss),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bunny_is_moving/Bunny Kiss Sticker by bunny_is_moving.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Bunny Is Moving Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_breadtree_happy_birthday_009',
          "title": 'Happy Birthday',
          "tags": %w(breadtree happy birthday),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/breadtree/Happy Birthday Sticker by BREAD TREE.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Bread Tree Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_pusheen_cat_love_010',
          "title": 'Cat Love',
          "tags": %w(pusheen cat love),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Cat Love Sticker by Pusheen.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Pusheen Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_pusheen_food_fast_food_cat_011',
          "title": 'Fast Food Cat',
          "tags": ['pusheen', 'cat', 'fast food'],
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_food/Fast Food Cat Sticker by Pusheen.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Pusheen Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_headspace_cat_relaxing_012',
          "title": 'Cat Relaxing',
          "tags": %w(headspace cat relaxing),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/headspace/Cat Relaxing Sticker by Headspace.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Headspace Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_we_transfer_sad_013',
          "title": 'Sad Sticker',
          "tags": %w(we_transfer sad),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/we_transfer/Sad Sticker Sticker by WeTransfer.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'WeTransfer Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_lili_and_marc_sad_cry_014',
          "title": 'Sad Cry',
          "tags": %w(lili_and_marc sad cry),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/lili_and_marc/Sad Cry Sticker by Jin.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Jin Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_bird_jinzhan_happy_cheers_015',
          "title": 'Happy Cheers',
          "tags": %w(bird_jinzhan happy cheers),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bird_jinzhan/Happy Cheers Sticker by Jin.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Jin Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_dog_and_cat_jinzhan_mew_mew_hug_016',
          "title": 'Mew Mew Hug',
          "tags": ['dog_and_cat_jinzhan', 'mew mew', 'hug'],
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/dog_and_cat_jinzhan/Mew Mew Hug Sticker by Jin.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Jin Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_bunny_is_moving_cat_smile_017',
          "title": 'Cat Smile',
          "tags": %w(bunny_is_moving cat smile),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bunny_is_moving/Cat Smile Sticker by bunny_is_moving.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Bunny Is Moving Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_breadtree_clap_applause_018',
          "title": 'Clap Applause',
          "tags": %w(breadtree clap applause),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/breadtree/Clap Applause Sticker by BREAD TREE.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Bread Tree Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_pusheen_sparkle_unicorn_019',
          "title": 'Sparkle Unicorn',
          "tags": %w(pusheen unicorn sparkle),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Sparkle Unicorn Sticker by Pusheen.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Pusheen Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_pusheen_food_cinnamon_roll_valentine_020',
          "title": 'Cinnamon Roll Valentine',
          "tags": %w(pusheen cinnamon valentine),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_food/Cinnamon Roll Valentine Sticker by Pusheen.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Pusheen Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_headspace_happy_cloud_021',
          "title": 'Happy Cloud',
          "tags": %w(headspace happy cloud),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/headspace/Happy Cloud Sticker by Headspace.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Headspace Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_we_transfer_wave_022',
          "title": 'Wave Sticker',
          "tags": %w(we_transfer wave),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/we_transfer/wave sticker by WeTransfer.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'WeTransfer Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_lili_and_marc_heart_love_023',
          "title": 'Heart Love',
          "tags": %w(lili_and_marc heart love),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/lili_and_marc/Heart Love Sticker by Jin.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Jin Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_bird_jinzhan_love_you_couple_024',
          "title": 'Love You Couple',
          "tags": %w(bird_jinzhan love couple),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bird_jinzhan/Love You Couple Sticker by Jin.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Jin Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_dog_and_cat_jinzhan_lets_go_cat_025',
          "title": 'Lets Go Cat',
          "tags": ['dog_and_cat_jinzhan', 'lets go', 'cat'],
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/dog_and_cat_jinzhan/Lets Go Cat Sticker by Jin.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Jin Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_bunny_is_moving_dance_dancing_026',
          "title": 'Dance Dancing',
          "tags": %w(bunny_is_moving dance dancing),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bunny_is_moving/Dance Dancing Sticker by bunny_is_moving.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Bunny Is Moving Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_breadtree_emoji_hello_027',
          "title": 'Emoji Hello',
          "tags": %w(breadtree emoji hello),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/breadtree/Emoji Hello Sticker by BREAD TREE.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Bread Tree Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_pusheen_happy_tea_time_028',
          "title": 'Happy Tea Time',
          "tags": %w(pusheen tea happy),
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Happy Tea Time Sticker by Pusheen.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Pusheen Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_pusheen_food_sunny_side_up_smile_029',
          "title": 'Sunny Side Up Smile',
          "tags": ['pusheen', 'sunny side up', 'smile'],
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_food/Sunny Side Up Smile Sticker by Pusheen.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Pusheen Studio',
          "format": 'gif',
      },
      {
        "id": 'sticker_headspace_thumbs_up_030',
          "title": 'Thumbs Up',
          "tags": ['headspace', 'thumbs up'],
          "images": [
            {
              "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/headspace/thumbs up Sticker by Headspace.gif',
            },
          ],
          "width": 180,
          "height": 180,
          "artist": 'Headspace Studio',
          "format": 'gif',
      },
    ]

    response = {
      "data": data,
    }
    render json: response
  end

  def search
    data = if params[:q] == 'Cute Animals'
             [
               {
                 "id": 'sticker_pusheen_happy_april_fools_dog_001',
                   "title": 'April Fools Day Dog',
                   "tags": ['pusheen', 'dog', 'april fools'],
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/April Fools Day Dog Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_happy_cat_adopt_002',
                   "title": 'Cat Adopt',
                   "tags": %w(pusheen cat adopt),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Cat Adopt Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_happy_cat_love_003',
                   "title": 'Cat Love',
                   "tags": %w(pusheen cat love),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Cat Love Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_happy_cat_005',
                   "title": 'Cat',
                   "tags": %w(pusheen cat),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Cat Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_happy_cat_toy_006',
                   "title": 'Cat Toy',
                   "tags": %w(pusheen cat toy),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Cat Toy Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_happy_cats_kitty_007',
                   "title": 'Cats Kitty',
                   "tags": %w(pusheen cat kitty),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Cats Kitty Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_happy_happy_magic_cat_010',
                   "title": 'Happy Magic Cat',
                   "tags": %w(pusheen cat magic),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Happy Magic Cat Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_happy_rainy_day_cat_013',
                   "title": 'Rainy Day Cat',
                   "tags": %w(pusheen cat rainy),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Rainy Day Cat Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_happy_sleepy_good_night_014',
                   "title": 'Sleepy Good Night',
                   "tags": ['pusheen', 'sleepy', 'good night'],
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Sleepy Good Night Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_food_cat_illustration_001',
                   "title": 'Cat Illustration (1)',
                   "tags": %w(pusheen cat illustration),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_food/Cat Illustration Sticker by Pusheen (1).gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_food_fast_food_cat_008',
                   "title": 'Fast Food Cat',
                   "tags": ['pusheen', 'cat', 'fast food'],
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_food/Fast Food Cat Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_food_hungry_cat_012',
                   "title": 'Hungry Cat (1)',
                   "tags": %w(pusheen cat hungry),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_food/Hungry Cat Sticker by Pusheen (1).gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_food_hungry_cat_014',
                   "title": 'Hungry Cat',
                   "tags": %w(pusheen cat hungry),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_food/Hungry Cat Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_food_upside_down_cat_021',
                   "title": 'Upside Down Cat',
                   "tags": ['pusheen', 'cat', 'upside down'],
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_food/Upside Down Cat Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_food_white_bread_cat_024',
                   "title": 'White Bread Cat',
                   "tags": ['pusheen', 'cat', 'white bread'],
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_food/White Bread Cat Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_dog_and_cat_jinzhan_happy_dog_009',
                   "title": 'Happy Dog (1)',
                   "tags": %w(dog_and_cat_jinzhan happy dog),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/dog_and_cat_jinzhan/Happy Dog Sticker by Jin (1).gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_dog_and_cat_jinzhan_happy_dog_010',
                   "title": 'Happy Dog',
                   "tags": %w(dog_and_cat_jinzhan happy dog),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/dog_and_cat_jinzhan/Happy Dog Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_dog_and_cat_jinzhan_lets_go_cat_014',
                   "title": 'Lets Go Cat',
                   "tags": ['dog_and_cat_jinzhan', 'lets go', 'cat'],
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/dog_and_cat_jinzhan/Lets Go Cat Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_dog_and_cat_jinzhan_mew_mew_hug_015',
                   "title": 'Mew Mew Hug',
                   "tags": ['dog_and_cat_jinzhan', 'mew mew', 'hug'],
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/dog_and_cat_jinzhan/Mew Mew Hug Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_dog_and_cat_jinzhan_mew_mew_sleeping_018',
                   "title": 'Mew Mew Sleeping',
                   "tags": ['dog_and_cat_jinzhan', 'mew mew', 'sleeping'],
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/dog_and_cat_jinzhan/Mew Mew Sleeping Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_bunny_is_moving_bunny_kiss_004',
                   "title": 'Bunny Kiss',
                   "tags": %w(bunny_is_moving bunny kiss),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bunny_is_moving/Bunny Kiss Sticker by bunny_is_moving.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'bunny_is_moving',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_bunny_is_moving_bunny_moving_005',
                   "title": 'Bunny Moving',
                   "tags": %w(bunny_is_moving bunny moving),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bunny_is_moving/Bunny Moving Sticker by bunny_is_moving.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'bunny_is_moving',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_bunny_is_moving_bunny_rabbit_009',
                   "title": 'Bunny Rabbit (1)',
                   "tags": %w(bunny_is_moving bunny rabbit),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bunny_is_moving/Bunny Rabbit Sticker by bunny_is_moving (1).gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'bunny_is_moving',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_bunny_is_moving_bunny_rabbit_010',
                   "title": 'Bunny Rabbit',
                   "tags": %w(bunny_is_moving bunny rabbit),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bunny_is_moving/Bunny Rabbit Sticker by bunny_is_moving.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'bunny_is_moving',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_bunny_is_moving_cat_smile_011',
                   "title": 'Cat Smile',
                   "tags": %w(bunny_is_moving cat smile),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bunny_is_moving/Cat Smile Sticker by bunny_is_moving.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'bunny_is_moving',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_bunny_is_moving_cat_012',
                   "title": 'Cat',
                   "tags": %w(bunny_is_moving cat),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bunny_is_moving/Cat Sticker by bunny_is_moving.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'bunny_is_moving',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_breadtree_pig_piggy_020',
                   "title": 'Pig Piggy (1)',
                   "tags": %w(breadtree pig piggy),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/breadtree/Pig Piggy Sticker by BREAD TREE (1).gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'BREAD TREE',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_breadtree_pig_piggy_021',
                   "title": 'Pig Piggy (2)',
                   "tags": %w(breadtree pig piggy),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/breadtree/Pig Piggy Sticker by BREAD TREE (2).gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'BREAD TREE',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_breadtree_pig_piggy_022',
                   "title": 'Pig Piggy',
                   "tags": %w(breadtree pig piggy),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/breadtree/Pig Piggy Sticker by BREAD TREE.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'BREAD TREE',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_headspace_cat_relaxing_001',
                   "title": 'Cat Relaxing',
                   "tags": %w(headspace cat relaxing),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/headspace/Cat Relaxing Sticker by Headspace.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Headspace',
                   "format": 'gif',
               },
             ]

           elsif params[:q] == 'Love & Emotions'
             [
               {
                 "id": 'sticker_pusheen_cat_love_003',
                   "title": 'Cat Love',
                   "tags": %w(pusheen cat love),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Cat Love Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_cat_people_love_004',
                   "title": 'Cat People Love',
                   "tags": ['pusheen', 'cat', 'people love'],
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Cat People Love Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_happy_dance_009',
                   "title": 'Happy Dance',
                   "tags": %w(pusheen happy dance),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Happy Dance Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_happy_magic_cat_010',
                   "title": 'Happy Magic Cat',
                   "tags": %w(pusheen cat magic),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Happy Magic Cat Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_happy_tea_time_011',
                   "title": 'Happy Tea Time',
                   "tags": %w(pusheen tea happy),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Happy Tea Time Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_cinnamon_roll_valentine_006',
                   "title": 'Cinnamon Roll Valentine',
                   "tags": %w(pusheen cinnamon valentine),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_food/Cinnamon Roll Valentine Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_we_transfer_i_love_you_flirt_004',
                   "title": 'I Love You Flirt',
                   "tags": %w(we_transfer love flirt),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/we_transfer/I Love You Flirt Sticker by WeTransfer.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'WeTransfer',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_we_transfer_happy_002',
                   "title": 'Happy Sticker (1)',
                   "tags": %w(we_transfer happy),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/we_transfer/Happy Sticker Sticker by WeTransfer (1).gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'WeTransfer',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_we_transfer_happy_003',
                   "title": 'Happy Sticker',
                   "tags": %w(we_transfer happy),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/we_transfer/Happy Sticker Sticker by WeTransfer.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'WeTransfer',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_lili_and_marc_heart_love_011',
                   "title": 'Heart Love',
                   "tags": %w(lili_and_marc heart love),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/lili_and_marc/Heart Love Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_lili_and_marc_love_you_hearts_013',
                   "title": 'Love You Hearts',
                   "tags": %w(lili_and_marc love hearts),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/lili_and_marc/Love You Hearts Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_lili_and_marc_happy_dance_008',
                   "title": 'Happy Dance',
                   "tags": %w(lili_and_marc happy dance),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/lili_and_marc/Happy Dance Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_lili_and_marc_happy_fly_009',
                   "title": 'Happy Fly',
                   "tags": %w(lili_and_marc happy fly),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/lili_and_marc/Happy Fly Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_lili_and_marc_happy_laugh_010',
                   "title": 'Happy Laugh',
                   "tags": %w(lili_and_marc happy laugh),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/lili_and_marc/Happy Laugh Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_bird_jinzhan_love_you_couple_013',
                   "title": 'Love You Couple',
                   "tags": %w(bird_jinzhan love couple),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bird_jinzhan/Love You Couple Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_bird_jinzhan_happy_cheers_010',
                   "title": 'Happy Cheers',
                   "tags": %w(bird_jinzhan happy cheers),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bird_jinzhan/Happy Cheers Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_bird_jinzhan_laugh_laughing_011',
                   "title": 'Laugh Laughing',
                   "tags": %w(bird_jinzhan laugh laughing),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bird_jinzhan/Laugh Laughing Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_dog_and_cat_jinzhan_i_love_you_hearts_013',
                   "title": 'I Love You Hearts',
                   "tags": %w(dog_and_cat_jinzhan love hearts),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/dog_and_cat_jinzhan/I Love You Hearts Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_dog_and_cat_jinzhan_mew_mew_hug_015',
                   "title": 'Mew Mew Hug',
                   "tags": ['dog_and_cat_jinzhan', 'mew mew', 'hug'],
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/dog_and_cat_jinzhan/Mew Mew Hug Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_dog_and_cat_jinzhan_happy_dog_009',
                   "title": 'Happy Dog (1)',
                   "tags": %w(dog_and_cat_jinzhan happy dog),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/dog_and_cat_jinzhan/Happy Dog Sticker by Jin (1).gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_dog_and_cat_jinzhan_happy_dog_010',
                   "title": 'Happy Dog',
                   "tags": %w(dog_and_cat_jinzhan happy dog),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/dog_and_cat_jinzhan/Happy Dog Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_bunny_is_moving_bunny_kiss_004',
                   "title": 'Bunny Kiss',
                   "tags": %w(bunny_is_moving bunny kiss),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bunny_is_moving/Bunny Kiss Sticker by bunny_is_moving.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Bunny is Moving',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_bunny_is_moving_happy_dance_014',
                   "title": 'Happy Dance',
                   "tags": %w(bunny_is_moving happy dance),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bunny_is_moving/Happy Dance Sticker by bunny_is_moving.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Bunny is Moving',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_bunny_is_moving_cat_smile_011',
                   "title": 'Cat Smile',
                   "tags": %w(bunny_is_moving cat smile),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bunny_is_moving/Cat Smile Sticker by bunny_is_moving.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Bunny is Moving',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_headspace_happy_character_003',
                   "title": 'Happy Character (1)',
                   "tags": %w(headspace happy character),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/headspace/Happy Character Sticker by Headspace (1).gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Headspace',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_headspace_happy_character_004',
                   "title": 'Happy Character',
                   "tags": %w(headspace happy character),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/headspace/Happy Character Sticker by Headspace.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Headspace',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_headspace_happy_dance_006',
                   "title": 'Happy Dance',
                   "tags": %w(headspace happy dance),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/headspace/Happy Dance Sticker by Headspace.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Headspace',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_headspace_happy_excited_007',
                   "title": 'Happy Excited',
                   "tags": %w(headspace happy excited),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/headspace/Happy Excited Sticker by Headspace.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Headspace',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_breadtree_happy_birthday_018',
                   "title": 'Happy Birthday',
                   "tags": %w(breadtree happy birthday),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/breadtree/Happy Birthday Sticker by BREAD TREE.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'BREAD TREE',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_sparkle_unicorn_017',
                   "title": 'Sparkle Unicorn',
                   "tags": %w(pusheen unicorn sparkle),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Sparkle Unicorn Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
             ]
           else
             [
               {
                 "id": 'sticker_pusheen_happy_april_fools_dog_001',
                   "title": 'April Fools Day Dog',
                   "tags": ['pusheen', 'dog', 'april fools'],
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/April Fools Day Dog Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_happy_cat_love_003',
                   "title": 'Cat Love',
                   "tags": %w(pusheen cat love),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Cat Love Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_happy_cat_toy_006',
                   "title": 'Cat Toy',
                   "tags": %w(pusheen cat toy),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Cat Toy Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_happy_happy_magic_cat_010',
                   "title": 'Happy Magic Cat',
                   "tags": %w(pusheen cat magic),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Happy Magic Cat Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_food_fast_food_cat_008',
                   "title": 'Fast Food Cat',
                   "tags": ['pusheen', 'cat', 'fast food'],
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_food/Fast Food Cat Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_food_hungry_cat_012',
                   "title": 'Hungry Cat (1)',
                   "tags": %w(pusheen cat hungry),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_food/Hungry Cat Sticker by Pusheen (1).gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_food_hungry_cat_014',
                   "title": 'Hungry Cat',
                   "tags": %w(pusheen cat hungry),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_food/Hungry Cat Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_food_upside_down_cat_021',
                   "title": 'Upside Down Cat',
                   "tags": ['pusheen', 'cat', 'upside down'],
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_food/Upside Down Cat Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_food_white_bread_cat_024',
                   "title": 'White Bread Cat',
                   "tags": ['pusheen', 'cat', 'white bread'],
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_food/White Bread Cat Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_dog_and_cat_jinzhan_happy_dog_009',
                   "title": 'Happy Dog (1)',
                   "tags": %w(dog_and_cat_jinzhan happy dog),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/dog_and_cat_jinzhan/Happy Dog Sticker by Jin (1).gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_dog_and_cat_jinzhan_happy_dog_010',
                   "title": 'Happy Dog',
                   "tags": %w(dog_and_cat_jinzhan happy dog),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/dog_and_cat_jinzhan/Happy Dog Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_dog_and_cat_jinzhan_lets_go_cat_014',
                   "title": 'Lets Go Cat',
                   "tags": ['dog_and_cat_jinzhan', 'lets go', 'cat'],
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/dog_and_cat_jinzhan/Lets Go Cat Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_dog_and_cat_jinzhan_mew_mew_hug_015',
                   "title": 'Mew Mew Hug',
                   "tags": ['dog_and_cat_jinzhan', 'mew mew', 'hug'],
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/dog_and_cat_jinzhan/Mew Mew Hug Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_bunny_is_moving_bunny_kiss_004',
                   "title": 'Bunny Kiss',
                   "tags": %w(bunny_is_moving bunny kiss),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bunny_is_moving/Bunny Kiss Sticker by bunny_is_moving.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'bunny_is_moving',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_bunny_is_moving_bunny_moving_005',
                   "title": 'Bunny Moving',
                   "tags": %w(bunny_is_moving bunny moving),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bunny_is_moving/Bunny Moving Sticker by bunny_is_moving.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'bunny_is_moving',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_bunny_is_moving_bunny_rabbit_009',
                   "title": 'Bunny Rabbit (1)',
                   "tags": %w(bunny_is_moving bunny rabbit),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bunny_is_moving/Bunny Rabbit Sticker by bunny_is_moving (1).gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'bunny_is_moving',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_bunny_is_moving_bunny_rabbit_010',
                   "title": 'Bunny Rabbit',
                   "tags": %w(bunny_is_moving bunny rabbit),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bunny_is_moving/Bunny Rabbit Sticker by bunny_is_moving.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'bunny_is_moving',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_bunny_is_moving_cat_smile_011',
                   "title": 'Cat Smile',
                   "tags": %w(bunny_is_moving cat smile),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bunny_is_moving/Cat Smile Sticker by bunny_is_moving.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'bunny_is_moving',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_breadtree_pig_piggy_020',
                   "title": 'Pig Piggy (1)',
                   "tags": %w(breadtree pig piggy),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/breadtree/Pig Piggy Sticker by BREAD TREE (1).gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'BREAD TREE',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_breadtree_pig_piggy_021',
                   "title": 'Pig Piggy (2)',
                   "tags": %w(breadtree pig piggy),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/breadtree/Pig Piggy Sticker by BREAD TREE (2).gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'BREAD TREE',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_breadtree_pig_piggy_022',
                   "title": 'Pig Piggy',
                   "tags": %w(breadtree pig piggy),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/breadtree/Pig Piggy Sticker by BREAD TREE.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'BREAD TREE',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_happy_cats_kitty_007',
                   "title": 'Cats Kitty',
                   "tags": %w(pusheen cat kitty),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Cats Kitty Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_food_cat_illustration_001',
                   "title": 'Cat Illustration (1)',
                   "tags": %w(pusheen cat illustration),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_food/Cat Illustration Sticker by Pusheen (1).gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_happy_rainy_day_cat_013',
                   "title": 'Rainy Day Cat',
                   "tags": %w(pusheen cat rainy),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Rainy Day Cat Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_dog_and_cat_jinzhan_mew_mew_sleeping_018',
                   "title": 'Mew Mew Sleeping',
                   "tags": ['dog_and_cat_jinzhan', 'mew mew', 'sleeping'],
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/dog_and_cat_jinzhan/Mew Mew Sleeping Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_bunny_is_moving_cat_012',
                   "title": 'Cat',
                   "tags": %w(bunny_is_moving cat),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/bunny_is_moving/Cat Sticker by bunny_is_moving.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'bunny_is_moving',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_happy_cat_005',
                   "title": 'Cat',
                   "tags": %w(pusheen cat),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Cat Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_pusheen_happy_sleepy_good_night_014',
                   "title": 'Sleepy Good Night',
                   "tags": ['pusheen', 'sleepy', 'good night'],
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/pusheen_happy/Sleepy Good Night Sticker by Pusheen.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Pusheen',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_dog_and_cat_jinzhan_lets_go_cat_014',
                   "title": 'Lets Go Cat',
                   "tags": ['dog_and_cat_jinzhan', 'lets go', 'cat'],
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/dog_and_cat_jinzhan/Lets Go Cat Sticker by Jin.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Jin',
                   "format": 'gif',
               },
               {
                 "id": 'sticker_headspace_cat_relaxing_001',
                   "title": 'Cat Relaxing',
                   "tags": %w(headspace cat relaxing),
                   "thumbnails": [
                     {
                       "url": 'https://s3.hn-1.cloud.cmctelecom.vn/prod/sticker/headspace/Cat Relaxing Sticker by Headspace.gif',
                         "spec": 'thumbnail_low',
                     },
                   ],
                   "width": 180,
                   "height": 180,
                   "artist": 'Headspace',
                   "format": 'gif',
               },
             ]

           end

    response = {
      "data": data,
    }

    render json: response
  end

  def packs
    file = File.read('packs.json')
    json_data = JSON.parse(file)

    response = json_data['data']['plStickerPacks'].map { |item| item.except('stickers') }
    render json: { data: response }
  end

  def show_packs
    file = File.read('packs.json')
    json_data = JSON.parse(file)
    response = json_data['data']['plStickerPacks'].find { |item| item['id'] == params[:id] }
    render json: { data: { stickers: response['stickers'] } }
  end

  def inventory
    # cache_key = "inventory_#{Rails.cache.read('mojitok_token')}"
    # cached_response = Rails.cache.read(cache_key)
    # if cached_response.nil?
    #   url = "#{END_POINT}/me/inventory"
    #   response = HTTP.headers('Mojitok-User-Access-Token' => Rails.cache.read('mojitok_token')).get(url)
    #   Rails.cache.write(cache_key, response.parse, expires_in: 1.day)
    #   render json: response.parse
    # else
    #   render json: cached_response
    # end

    file = File.read('packs.json')
    response = JSON.parse(file)

    render json: response
  end

  def tag2stickers_emoji
    parameters = request.parameters.except(:authenticity_token, :controller, :action, :utf8, :commit)
    cache_key = "emoji_#{parameters.to_param}"
    cached_response = Rails.cache.read(cache_key)
    if cached_response.nil?
      url = "#{END_POINT}/tag2stickers/emoji"
      response = HTTP.headers('Mojitok-User-Access-Token' => Rails.cache.read('mojitok_token')).get(url, params: parameters.merge(lang: :vi, include: [:STICKER_PACK, :CREATOR]))
      Rails.cache.write(cache_key, response.parse, expires_in: 1.day)
      render json: response.parse
    else
      render json: cached_response
    end
  end

  def tag2stickers_emotion
    parameters = request.parameters.except(:authenticity_token, :controller, :action, :utf8, :commit)
    cache_key = "emotion_#{parameters.to_param}"
    cached_response = Rails.cache.read(cache_key)
    if cached_response.nil?
      url = "#{END_POINT}/tag2stickers/emotion"
      response = HTTP.headers('Mojitok-User-Access-Token' => Rails.cache.read('mojitok_token')).get(url, params: parameters.merge(lang: :vi, include: [:STICKER_PACK, :CREATOR]))
      Rails.cache.write(cache_key, response.parse, expires_in: 1.day)
      render json: response.parse
    else
      render json: cached_response
    end
  end

  def tags_keyword
    parameters = request.parameters.except(:authenticity_token, :controller, :action, :utf8, :commit)
    url = "#{END_POINT}/tags/keyword"
    response = HTTP.headers('Mojitok-Application-Id' => MOJITOK_ID).get(url, params: parameters.merge(lang: :vi, type: :TOP_20))
    render json: response.parse
  end

  def history_stickers
    stickers = HistorySticker.where(account_id: current_account.id).order(updated_at: :desc).limit(20)
    render json: stickers, status: 200
  end

  private

  def generate_token
    if Rails.cache.read('mojitok_token').nil?
      url = "#{END_POINT}/auth-tokens/issue"
      data = { "User-Identifier": 'string' }
      response = HTTP.headers('Mojitok-Application-Id' => MOJITOK_ID, 'Mojitok-Application-Token' => MOJITOK_APP_TOKEN).post(url, json: data)
      Rails.cache.write('mojitok_token', response.parse['Mojitok-User-Access-Token'], expires_in: 1.hour)
    end
  end
end
