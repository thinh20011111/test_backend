# frozen_string_literal: true

require "sidekiq_unique_jobs/web"
require "sidekiq-scheduler/web"
require 'sidekiq/web'
require 'sidekiq-status/web'

Rails.application.routes.draw do
  root "home#index"

  mount LetterOpenerWeb::Engine, at: "letter_opener" if Rails.env.development?
  get "health", to: "health#show"

  authenticate :user, lambda { |u| u.admin? } do
    mount Sidekiq::Web, at: "sidekiq", as: :sidekiq
    mount PgHero::Engine, at: "pghero", as: :pghero
    mount RailsPerformance::Engine, at: '/rails/performance' if defined?(RailsPerformance)
  end

  use_doorkeeper do
    controllers authorizations: "oauth/authorizations",
                authorized_applications: "oauth/authorized_applications",
                tokens: "oauth/tokens"
  end

  get ".well-known/host-meta", to: "well_known/host_meta#show", as: :host_meta, defaults: { format: "xml" }
  get ".well-known/nodeinfo", to: "well_known/nodeinfo#index", as: :nodeinfo, defaults: { format: "json" }
  get ".well-known/webfinger", to: "well_known/webfinger#show", as: :webfinger
  get ".well-known/change-password", to: redirect("/auth/edit")

  get "/nodeinfo/2.0", to: "well_known/nodeinfo#show", as: :nodeinfo_schema

  get "manifest", to: "manifests#show", defaults: { format: "json" }
  get "intent", to: "intents#show"
  get "custom.css", to: "custom_css#show", as: :custom_css

  resource :instance_actor, path: "actor", only: [:show] do
    resource :inbox, only: [:create], module: :activitypub
    resource :outbox, only: [:show], module: :activitypub
  end

  devise_scope :user do
    get "/invite/:invite_code", to: "auth/registrations#new", as: :public_invite

    namespace :auth do
      resource :setup, only: [:show, :update], controller: :setup
      resource :challenge, only: [:create], controller: :challenges
      get "sessions/security_key_options", to: "sessions#webauthn_options"
    end
  end

  devise_for :users, path: "auth", controllers: {
            omniauth_callbacks: "auth/omniauth_callbacks",
            sessions: "auth/sessions",
            passwords: "auth/passwords",
            confirmations: "auth/confirmations",
          }

  get "/users/:username", to: redirect("/@%{username}"), constraints: lambda { |req| req.format.nil? || req.format.html? }
  get "/authorize_follow", to: redirect { |_, request| "/authorize_interaction?#{request.params.to_query}" }

  resources :accounts, path: "users", only: [:show], param: :username do
    get :remote_follow, to: "remote_follow#new"
    post :remote_follow, to: "remote_follow#create"

    resources :statuses, only: [:show] do
      member do
        get :activity
        get :embed
      end

      resources :replies, only: [:index], module: :activitypub
    end

    resources :followers, only: [:index], controller: :follower_accounts
    resources :following, only: [:index], controller: :following_accounts
    resource :follow, only: [:create], controller: :account_follow
    resource :unfollow, only: [:create], controller: :account_unfollow

    resource :outbox, only: [:show], module: :activitypub
    resource :inbox, only: [:create], module: :activitypub
    resource :claim, only: [:create], module: :activitypub
    resources :collections, only: [:show], module: :activitypub
    resource :followers_synchronization, only: [:show], module: :activitypub
  end

  resource :inbox, only: [:create], module: :activitypub

  get "/@:username", to: "accounts#show", as: :short_account
  get "/@:username/with_replies", to: "accounts#show", as: :short_account_with_replies
  get "/@:username/media", to: "accounts#show", as: :short_account_media
  get "/@:username/tagged/:tag", to: "accounts#show", as: :short_account_tag
  get "/@:account_username/:id", to: "statuses#show", as: :short_account_status
  get "/@:account_username/:id/embed", to: "statuses#embed", as: :embed_short_account_status

  get "/interact/:id", to: "remote_interaction#new", as: :remote_interaction
  post "/interact/:id", to: "remote_interaction#create"

  get "/explore", to: "directories#index", as: :explore
  get "/settings", to: redirect("/settings/profile")

  namespace :settings do
    resource :profile, only: [:show, :update] do
      resources :pictures, only: :destroy
    end

    get :preferences, to: redirect("/settings/preferences/appearance")

    namespace :preferences do
      resource :appearance, only: [:show, :update], controller: :appearance
      resource :notifications, only: [:show, :update]
      resource :other, only: [:show, :update], controller: :other
    end

    resource :import, only: [:show, :create]
    resource :export, only: [:show, :create]

    namespace :exports, constraints: { format: :csv } do
      resources :follows, only: :index, controller: :following_accounts
      resources :blocks, only: :index, controller: :blocked_accounts
      resources :mutes, only: :index, controller: :muted_accounts
      resources :lists, only: :index, controller: :lists
      resources :domain_blocks, only: :index, controller: :blocked_domains
      resources :bookmarks, only: :index, controller: :bookmarks
    end

    resources :two_factor_authentication_methods, only: [:index] do
      collection do
        post :disable
      end
    end

    resource :otp_authentication, only: [:show, :create], controller: "two_factor_authentication/otp_authentication"

    resources :webauthn_credentials, only: [:index, :new, :create, :destroy],
                                     path: "security_keys",
                                     controller: "two_factor_authentication/webauthn_credentials" do
      collection do
        get :options
      end
    end

    namespace :two_factor_authentication do
      resources :recovery_codes, only: [:create]
      resource :confirmation, only: [:new, :create]
    end

    resources :applications, except: [:edit] do
      member do
        post :regenerate
      end
    end

    resource :delete, only: [:show, :destroy]
    resource :migration, only: [:show, :create]

    namespace :migration do
      resource :redirect, only: [:new, :create, :destroy]
    end

    resources :aliases, only: [:index, :create, :destroy]
    resources :sessions, only: [:destroy]
    resources :featured_tags, only: [:index, :create, :destroy]
    resources :login_activities, only: [:index]
  end

  resources :media, only: [:show] do
    get :player
  end

  resources :tags, only: [:show]
  resources :emojis, only: [:show]
  resources :invites, only: [:index, :create, :destroy]
  resources :filters, except: [:show]
  resource :relationships, only: [:show, :update]
  resource :statuses_cleanup, controller: :statuses_cleanup, only: [:show, :update]

  get "/public", to: "public_timelines#show", as: :public_timeline
  get "/media_proxy/:id/(*any)", to: "media_proxy#show", as: :media_proxy

  resource :authorize_interaction, only: [:show, :create]
  resource :share, only: [:show, :create]

  namespace :admin do
    get "/dashboard", to: "dashboard#index"

    resources :domain_allows, only: [:new, :create, :show, :destroy]
    resources :domain_blocks, only: [:new, :create, :show, :destroy, :update, :edit]

    resources :email_domain_blocks, only: [:index, :new, :create, :destroy]
    resources :action_logs, only: [:index]
    resources :warning_presets, except: [:new]

    resources :announcements, except: [:show] do
      member do
        post :publish
        post :unpublish
      end
    end

    resource :settings, only: [:edit, :update]
    resources :site_uploads, only: [:destroy]

    resources :invites, only: [:index, :create, :destroy] do
      collection do
        post :deactivate_all
      end
    end

    resources :relays, only: [:index, :new, :create, :destroy] do
      member do
        post :enable
        post :disable
      end
    end

    resources :instances, only: [:index, :show, :destroy], constraints: { id: /[^\/]+/ } do
      member do
        post :clear_delivery_errors
        post :restart_delivery
        post :stop_delivery
      end
    end

    resources :rules

    resources :reports, only: [:index, :show] do
      member do
        post :assign_to_self
        post :unassign
        post :reopen
        post :resolve
      end

      resources :reported_statuses, only: [:create]
    end

    resources :report_notes, only: [:create, :destroy]

    resources :accounts, only: [:index, :show, :destroy] do
      member do
        post :enable
        post :unsensitive
        post :unsilence
        post :unsuspend
        post :redownload
        post :remove_avatar
        post :remove_header
        post :memorialize
        post :approve
        post :reject
        post :unblock_email
      end

      collection do
        post :batch
      end

      resource :change_email, only: [:show, :update]
      resource :reset, only: [:create]
      resource :action, only: [:new, :create], controller: "account_actions"
      resources :statuses, only: [:index, :show, :create, :update, :destroy]
      resources :relationships, only: [:index]

      resource :confirmation, only: [:create] do
        collection do
          post :resend
        end
      end

      resource :role, only: [] do
        member do
          post :promote
          post :demote
        end
      end
    end

    resources :users, only: [] do
      resource :two_factor_authentication, only: [:destroy]
      resource :sign_in_token_authentication, only: [:create, :destroy]
    end

    resources :custom_emojis, only: [:index, :new, :create] do
      collection do
        post :batch
      end
    end

    resources :ip_blocks, only: [:index, :new, :create] do
      collection do
        post :batch
      end
    end

    resources :account_moderation_notes, only: [:create, :destroy]
    resource :follow_recommendations, only: [:show, :update]
    resources :tags, only: [:show, :update]

    namespace :trends do
      resources :links, only: [:index] do
        collection do
          post :batch
        end
      end

      resources :tags, only: [:index] do
        collection do
          post :batch
        end
      end

      namespace :links do
        resources :preview_card_providers, only: [:index], path: :publishers do
          collection do
            post :batch
          end
        end
      end
    end
  end

  get "/admin", to: redirect("/admin/dashboard", status: 302)

  namespace :api do
    # OEmbed
    get "/oembed", to: "oembed#show", as: :oembed

    # JSON / REST API
    namespace :admin do
      resources :projects do
        member do
          post :verify_respond
        end
      end
      resources :courses do
        member do
          post :verify_respond
        end
      end

      resources :project_request_invests do
        member do
          post :verify_respond
        end
      end

      resources :account_request_certifications do
        member do
          post :verify_respond
        end
      end
      post :approve_request_certifications, to: "account_request_certifications#approve_request"
      post :approved_report_violation, to: "report_violations#approved_report_violation"
      post :approved_complain, to: "complains#approved_complain"
      resources :decentralization
      patch :add_permission, to: "decentralization#add_permission"
      delete :destroy_permission, to: "decentralization#destroy_permission"
      resources :report_violations, only: [:index, :update, :show, :destroy]
      resources :complains, only: [:index, :update, :show, :destroy]
      patch :rejected_multi_report, to: "report_violations#rejected_multi_report"
      resources :pages, only: [:index, :show, :update] do
        member do
          patch :verification_title
        end
      end
      resources :reports, only: [:index, :show, :update, :destroy]
      patch :rejected_multi_report_post, to: "reports#rejected_multi_report_post"
      resources :tags, only: [:index, :show, :update]
      resources :identity_verifications, only: [:index, :update, :show]
      resources :page_identity_verifications, only: [:index, :update, :show]
      resources :page_blood_donations, only: [:index, :update, :show]
      resources :earn_moneys, only: [:index, :update, :show]
      resources :feedbacks, only: [:index, :update, :show]
      resources :accounts, only: [:index]
      resources :groups, only: [:index]
      get :list_admin, to: "accounts#list_admin"
      resources :report_gov, only: [:create]
      resources :config_ecoin, only: [:index, :create, :update]
      resources :campaigns, only: [:index, :show, :create, :update, :destroy]
      resources :places, only: [:index, :show, :update]
      resources :vouchers, only: [:index, :show, :create, :update, :destroy]
      resources :measurements, only: [:index, :show, :create, :update, :destroy]
      resources :musics, only: [:index, :update, :show]
      resources :playlists, only: [:index, :update, :show, :create]
      resources :customer_cares, only: [:index, :show, :create, :destroy, :update]
      resources :sounds, only: [:index, :create, :show]
      resources :events, only: [:index, :show, :update]
      resources :recruits, only: [:index, :show, :update]
      resources :update_partner_rolls, only: [:update]
      patch "approval_sounds", to: "sounds#approval_sounds"
      get :dashboard, to: "statistics#dashboard"
      get :statuses, to: "statuses#index"
      delete 'statuses/:id', to: "statuses#destroy"
      patch 'statuses/:id/reset_bad_status', to: "statuses#reset_bad_status"
      resources :post_categories, only: [:index]
      resources :human_resources, only: [:index, :create, :show, :update, :destroy]
      get :admin_menu, to: "admin_menus#index"
      get :admin_menu_all, to: "admin_menus#list_menu_all"
    end

    namespace :v1 do
      post "registrations", to: "registrations#create"
      post "forgot_password", to: "registrations#reset_password_instructions"
      post "verify_otp", to: "registrations#verify_otp"
      post "reset_password", to: "registrations#reset_password"
      post "change_password", to: "registrations#change_password"
      post "valid_password", to: "registrations#valid_password"
      post "reconfirmation", to: "registrations#reconfirmation_instructions"
      get "validate_email", to: "registrations#validate_email"
      post "validate_phone_number", to: "accounts/abouts#validate_phone_number"
      post "authorization", to: "registrations#authorization"
      post "apple", to: "registrations#apple"
      post "confirm_phone_number", to: "registrations#confirm_phone_number"
      post "confirm_registered_phone_number", to: "registrations#confirm_registered_phone_number"
      post "check_phone_number_verification", to: "registrations#check_phone_number_verification"
      post "/check_identity_account", to: "identity_verifications#check_identity_account"
      post "/safe_gaurd", to: "statuses#update_safe_guard"
      resources :allow_notification_posts, only: [:create, :destroy]
      get "top_projects", to: "projects#top_projects"
      get "/advertised_projects", to: "projects#advertised_projects"

      post "/block_chat_page", to: "pages#block_chat_page"
      post "/unblock_chat_page", to: "pages#unblock_chat_page"

      resources :chat_links, only: [:index]
      resources :sounds, only: [:index]

      resources :projects do
        resource :invitations, only: [:show, :create, :destroy], controller: "projects/invitations" do
          member do
            post :invitations_respond
          end
        end
        post :share
        resource :invitation_hosts, only: [:show], controller: "projects/invitation_hosts" do
          member do
            post :invitations_respond
          end
        end
        resource :project_followers, only: [:show, :create, :update, :destroy], controller: "projects/project_followers"
        resources :faqs, only: [:index, :create, :update, :destroy], controller: "projects/faqs"
        resource :hosts, only: [:show, :destroy], controller: "projects/hosts"
        resource :request_invests, only: [:create], controller: "projects/request_invests"
        member do
          post :transaction
          get :list_backer
        end
        resources :project_reports, only: [:create], controller: "projects/project_reports"
        resources :media_attachments, only: :index, controller: "projects/media_attachments"
      end

      resources :recruits do
        post :share
        resource :recruit_followers, only: [:show, :create, :update, :destroy], controller: "recruits/recruit_followers"
        resource :recruit_applies, only: [:show, :create], controller: "recruits/recruit_applies" do
          member do
            post :applies_respond
          end
        end
        resource :invitations, only: [:show, :create, :destroy], controller: "recruits/invitations" do
          member do
            post :invitations_respond
          end
        end
      end

      resources :courses do
        member do
          post :send_approval
          post :payment_course
          get :list_participants
        end
        resource :course_followers, only: [:show, :create, :update, :destroy], controller: "courses/course_followers"
        resource :hosts, only: [:show, :destroy], controller: "courses/hosts"
        resource :invitations, only: [:show, :create, :destroy], controller: "courses/invitations" do
          member do
            post :invitations_respond
          end
        end
        resource :invitation_hosts, only: [:show], controller: "courses/invitation_hosts" do
          member do
            post :invitation_respond
          end
        end
        resources :course_chapters, only: [:index, :create, :update, :destroy], controller: "courses/course_chapters"
        resources :course_faqs, only: [:index, :create, :update, :destroy], controller: "courses/course_faqs"
        resources :course_rating, only: [:index, :create, :update, :destroy], controller: "courses/course_rating"
      end

      resources :products do
        resources :product_variants, only: [:update], controller: "products/product_variants"
        resources :product_followers, only: [:index, :create, :update, :destroy], controller: "products/product_followers"
        member do
          get :list_rating
          post :response_rating
        end
        resource :invitations, only: [:create], controller: "products/invitations" do
          member do
            post :invitations_respond
          end
        end
      end

      resources :product_managements
      resources :top_search_products, only: [:index]
      resources :campaigns, only: [:index, :show, :create]
      resources :vouchers, only: [:index, :show, :create, :update, :destroy]
      resources :my_vouchers, only: [:index, :create, :destroy]
      resources :flash_sales, only: [:index, :show, :create, :update, :destroy] do
        member do
          get :products
          patch :active_flash_sale
        end
      end
      resources :size_charts, only: [:index, :show, :create, :update, :destroy]
      get "size_chart_category" => "size_charts#size_chart_category"
      resources :bank_accounts, only: [:index, :show, :create, :update, :destroy]
      get "bank_lists" => "bank_accounts#bank_lists"
      get "bank_branches_lists" => "bank_accounts#bank_branches_lists"
      get "list_page_categories" => "products#list_page_categories"
      post "follow_products" => "products#follow_products"
      get "products_flash_sale_now" => "products#products_flash_sale_now"
      resources :bundle_deals, only: [:index, :show, :create, :update, :destroy]
      resources :merchant_payment_requests, only: [:index, :show, :create]
      resources :refund_requests, only: [:index, :show, :create, :update, :destroy]
      get "reactions_logs" => "accounts/account_activity_logs#reactions_logs"
      get "status_logs" => "accounts/account_activity_logs#status_logs"
      get "bookmark_collections_logs" => "accounts/account_activity_logs#bookmark_collections_logs"
      get "status_bookmarks_logs" => "accounts/account_activity_logs#status_bookmarks_logs"
      get "pages_logs" => "accounts/account_activity_logs#pages_logs"

      resources :product_keywords, only: [:index]
      get "/product_category_search", to: "product_keywords#product_category_search"
      get "/product_category_guide", to: "product_categories#product_category_guide"
      resources :brands, only: [:index, :show, :create, :update, :destroy]
      get "/list_brand_by_product_category", to: "brands#list_brand_by_product_category"
      delete "remove_products", to: "product_managements#remove_products"
      patch "unvisibility_products", to: "product_managements#unvisibility_products"

      get "/product_search", to: "product_search#index", as: :product_search
      get "/product_search_histories", to: "product_search#product_search_histories", as: :product_search_histories
      get "/search_pages", to: "product_search#search_pages", as: :search_pages
      get "/count_orders", to: "orders#count_orders"
      post "/check_voucher", to: "orders#check_voucher"
      get "/list_cancel_reasons", to: "orders#list_cancel_reasons"
      get "/page_detail_product_categories", to: "product_categories#page_detail_product_categories"

      resources :shopping_carts
      get "/count_product_in_shopping_carts", to: "shopping_carts#count_product_in_shopping_carts"
      resources :delivery_addresses
      get "list_provinces" => "delivery_addresses#list_provinces"
      get "list_districts" => "delivery_addresses#list_districts"
      get "list_wards" => "delivery_addresses#list_wards"

      resources :orders do
        member do
          post :payment_order
          post :verify_delivered
        end
        resources :product_rating, only: [:create, :update, :destroy], controller: "orders/product_rating"
      end

      resources :course_content_library, only: [:index], controller: "course_content_library"
      resources :course_lessons, only: [:index, :show, :create, :update, :destroy]
      resources :comments do
        resources :favourite, only: [:create, :index],  controller: "comments/favourites"  
        post :reaction_post, to: "comments/favourites#reaction_post"  
        post :unfavourite, to: "comments/favourites#destroy"
      end
     
      resources :statuses, only: [:create, :update, :show, :destroy] do
        get "/show_count", to: "statuses#show_count"
        scope module: :statuses do
          resources :reblogged_by, controller: :reblogged_by_accounts, only: :index
          resources :favourited_by, controller: :favourited_by_accounts, only: :index
          resource :reblog, only: [:show]
          post :unreblog, to: "reblogs#destroy"

          resource :favourite, only: :create
          post :unfavourite, to: "favourites#destroy"

          resource :mute, only: :create
          post :unmute, to: "mutes#destroy"

          resource :pin, only: :create
          post :unpin, to: "pins#destroy"

          post :reaction_post, to: "favourites#reaction_post"
        end

        member do
          get :context
          get :mentions
          post :complete_target
          patch :unmentions
          get :comment_display_name
        end
        resources :comments, controller: "statuses/comments" 
      end
      # post '/check_status', to: 'earn_moneys#check_status'
      resources :earn_moneys, only: [:show, :create, :update]
      resources :feedbacks, only: [:create]
      resources :identity_verifications, only: [:index, :create, :update, :show]

      get "/posts/:post_id", to: "statuses#show_post"

      namespace :timelines do
        resource :home, only: :show, controller: :home
        resource :moment, only: :show, controller: :moment
        resource :watch, only: :show, controller: :watch
        resource :public, only: :show, controller: :public
        resources :tag, only: :show
        resources :list, only: :show
        resources :group, only: :show do
          member do
            get :search
          end
        end
        resources :page, only: :show do
          member do
            get :search
          end
        end
        resources :event, only: :show
        resources :project, only: :show
        resources :course, only: :show
        resource :group_collection, only: :show, controller: :group_collection
        resource :friend, only: :show, controller: :friend
        resource :livestream, only: :show, controller: :livestream
      end

      namespace :discovers do
        resource :moment, only: :show, controller: :moment
        resource :watch, only: :show, controller: :watch
      end

      namespace :suggestions do
        resource :group, only: :show, controller: :group
        resource :page, only: :show, controller: :page
        resource :moment, only: :show, controller: :moment
        resource :watch, only: :show, controller: :watch
        resource :event, only: :show, controller: :event
        resource :friendship, only: [:show, :destroy], controller: :friendship
        resource :series, only: :show, controller: :series
        resource :livestream, only: :show, controller: :livestream
        resource :course, only: :show, controller: :course
        resource :project, only: :show, controller: :project
        resource :recruit, only: :show, controller: :recruit
      end
      get :top_livestream, to: "suggestions/livestream#top_livestream"
      get :series_friend_follow, to: "suggestions/series#series_friend_follow"

      resources :streaming, only: [:index]
      resources :custom_emojis, only: [:index]
      resources :suggestions, only: [:index, :destroy]
      resources :scheduled_statuses, only: [:index, :show, :update, :destroy]
      resources :preferences, only: [:index]

      resources :announcements, only: [:index] do
        scope module: :announcements do
          resources :reactions, only: [:update, :destroy]
        end

        member do
          post :dismiss
        end
      end

      # namespace :crypto do
      #   resources :deliveries, only: :create

      #   namespace :keys do
      #     resource :upload, only: [:create]
      #     resource :query,  only: [:create]
      #     resource :claim,  only: [:create]
      #     resource :count,  only: [:show]
      #   end

      #   resources :encrypted_messages, only: [:index] do
      #     collection do
      #       post :clear
      #     end
      #   end
      # end

      resources :conversations, only: [:index, :destroy] do
        member do
          post :read
        end
      end

      resources :media, only: [:create, :update, :show, :destroy]
      resources :comment_attachments, only: [:create]
      resources :blocks, only: [:index, :create, :destroy]
      resources :mutes, only: [:index]
      resources :favourites, only: [:index]
      resources :bookmarks, only: [:index, :create, :destroy]
      resources :bookmark_collections, only: [:index, :create, :show, :update, :destroy]
      resources :shortcuts, only: [:index, :create]
      resources :reports, only: [:create]
      resources :trends, only: [:index], controller: "trends/tags"
      resources :filters, only: [:index, :create, :show, :update, :destroy]
      resources :endorsements, only: [:index]
      resources :markers, only: [:index, :create]

      namespace :apps do
        get :verify_credentials, to: "credentials#show"
      end

      resources :apps, only: [:create]

      namespace :trends do
        resources :links, only: [:index]
        resources :tags, only: [:index]
      end

      namespace :emails do
        resources :confirmations, only: [:create]
      end

      resource :instance, only: [:show] do
        resources :peers, only: [:index], controller: "instances/peers"
        resource :activity, only: [:show], controller: "instances/activity"
        resources :rules, only: [:index], controller: "instances/rules"
      end

      resource :domain_blocks, only: [:show, :create, :destroy]
      resource :directory, only: [:show]

      resources :follow_requests, only: [:index] do
        member do
          post :authorize
          post :reject
        end
      end

      resources :notifications, only: [:index, :show] do
        collection do
          post :clear
        end

        member do
          post :dismiss
          post :read
        end
      end

      namespace :accounts do
        get :verify_credentials, to: "credentials#show"
        patch :update_credentials, to: "credentials#update"
        resource :search, only: :show, controller: :search
        resource :lookup, only: :show, controller: :lookup
        resources :relationships, only: :index
      end

      resources :friendship_requests, only: :index
      resources :account_featured_contents, only: [:create, :update, :destroy]

      get "/requested_friendships", to: "friendship_requests#requests"
      post "/suspend", to: "accounts#suspend"
      post "/unsuspend", to: "accounts#unsuspend"
      resources :account_request_certifications, only: [:create, :index]
      resources :accounts, only: [:create, :show], :constraints => { :id => /.*/ } do
        resources :statuses, only: :index, controller: "accounts/statuses"
        # get '/life_events', to: 'accounts/statuses#life_event'
        get "/search", to: "accounts/statuses#search"
        get "/mentions_statuses", to: "accounts/statuses#mentions_statuses"
        patch "/update_mentions_statuses", to: "accounts/statuses#update_mentions_statuses"
        resources :followers, only: :index, controller: "accounts/follower_accounts"
        resources :friendships, only: :index, controller: "accounts/friendships"
        resources :followings, only: :index, controller: "accounts/following_accounts"
        resources :lists, only: :index, controller: "accounts/lists"
        resources :identity_proofs, only: :index, controller: "accounts/identity_proofs"
        resources :featured_tags, only: :index, controller: "accounts/featured_tags"
        resource :follow_moments, only: [:show], controller: "accounts/follow_moments" do
          member do
            get :suggest_moments
          end
        end
        resources :featured_contents, only: [:index, :show], controller: "accounts/featured_contents" do
          member do
            get :media_attachments
          end
        end
        resources :media_attachments, only: :index, controller: "accounts/media_attachments"
        member do
          post :follow
          post :friendship_requests
          post :cancel_friendship_requests
          post :approve_friendship
          post :unfriend
          post :reject_friendship
          post :unfollow
          post :remove_from_followers
          post :block
          post :unblock
          post :mute
          post :unmute
        end

        resources :pin, only: [:index, :create], controller: "accounts/pins"
        post :unpin, to: "accounts/pins#destroy"
        resource :note, only: :create, controller: "accounts/notes"
        resources :abouts, only: :index, controller: "accounts/abouts"
        resources :albums, only: :index, controller: "accounts/albums"
        resource :page_likes, only: [:show], controller: "accounts/page_likes" do
          member do
            get :page_likes_watch
          end
        end
        resource :family_relationships, only: [:show], controller: "accounts/family_relationships"
        resources :account_resumes, only: [:index, :show, :create, :update, :destroy], controller: "accounts/account_resumes"
        resources :life_events, only: [:index, :update, :destroy], controller: "accounts/life_events"
      end
      resource :account_settings, only: [:show, :create], controller: "account_settings"
      resources :block_pages, only: [:index, :create, :destroy], controller: "block_pages"
      resources :block_invitation_events, only: [:index, :create, :destroy], controller: "block_invitation_events"
      resources :block_messages, only: [:index, :create, :destroy], controller: "block_messages"
      resources :albums, controller: "albums"
      get "albums/:id/media_attachments" => "albums#media_attachments"

      resources :lists, only: [:index, :create, :show, :update, :destroy] do
        resource :accounts, only: [:show, :create, :destroy], controller: "lists/accounts"
      end

      resource :page_invitation_follows, only: [:show], controller: "page_invitation_follows"
      resource :page_invitations, only: [:show], controller: "page_invitations"
      resource :group_invitations, only: [:show], controller: "group_invitations"
      resource :event_invitations, only: [:show], controller: "event_invitations"
      resource :project_invitations, only: [:show], controller: "project_invitations"
      resource :recruit_invitations, only: [:show], controller: "recruit_invitations"
      resource :recruit_applies, only: [:show], controller: "recruit_applies"
      resource :course_invitations, only: [:show], controller: "course_invitations"
      resource :event_invitation_hosts, only: [:show], controller: "event_invitation_hosts"
      resource :project_invitation_hosts, only: [:show], controller: "project_invitation_hosts"
      resource :product_invitations, only: [:show], controller: "product_invitations"
      resource :group_join_requests, only: [:show], controller: "group_join_requests"
      resource :friendships, only: [:show], controller: "friendships"
      get "mutual_friend/:id" => "friendships#mutual_friend"
      get "friend_suggestions" => "friendships#friend_suggestions"
      post "remove_friendship_suggestions" => "friendships#remove_friendship_suggestions"
      post "check_friends" => "friendships#check_friends"

      namespace :featured_tags do
        get :suggestions, to: "suggestions#index"
      end

      resources :featured_tags, only: [:index, :create, :destroy]

      resources :polls, only: [:create, :show] do
        resources :votes, only: [:create, :update], controller: "polls/votes"
      end
      get "polls/:poll_id/list_account" => "polls/votes#list_account"

      namespace :push do
        resource :subscription, only: [:create, :show, :update, :destroy]
      end

      namespace :admin do
        resources :accounts, only: [:index, :show, :destroy] do
          member do
            post :enable
            post :unsensitive
            post :unsilence
            post :unsuspend
            post :approve
            post :reject
          end

          resource :action, only: [:create], controller: "account_actions"
        end

        resources :reports, only: [:index, :show] do
          member do
            post :assign_to_self
            post :unassign
            post :reopen
            post :resolve
          end
        end

        namespace :trends do
          resources :tags, only: [:index]
        end

        post :measures, to: "measures#create"
        post :dimensions, to: "dimensions#create"
        post :retention, to: "retention#create"
      end
      # resources :groups, only: [:index,:create, :show, :update, :destroy] do
      #   member do
      #     post :make_me_admin
      #   end
      # end
      post :group_relationships, to: "group_relationships#relationships"
      resources :categories, only: [:index, :new, :create, :edit, :update, :destroy]
      resources :report_categories, only: [:index]
      resources :feedback_categories, only: [:index]
      resources :report_violations, only: [:create]
      resources :complains, only: [:create]
      resources :group_types, only: [:index]

      resources :groups, only: [:index, :create, :show, :update, :destroy], :constraints => { :id => /.*/ } do
        member do
          delete "/statuses/:status_id", to: "groups#destroy_status"
          post "/statuses/:status_id/approve", to: "groups#approve_status"

          get "/member_search", to: "groups#member_search"
          get "/removed_accounts_search", to: "groups#removed_accounts_search"

          delete "/leave", to: "groups#leave_group"
        end
        post "/block_and_remove_status", to: "groups/removed_accounts#block_and_remove_status"
        get "/category/:category", to: "groups#by_category"
        get "/tag/:tag", to: "groups#by_tag"
        get "/follow_group", to: "groups#follow_group"
        get "/unfollow_group", to: "groups#unfollow_group"
        get "/get_activity_member", to: "groups#get_activity_member"

        resources :accounts, only: [:index, :show, :create, :update, :destroy], controller: "groups/accounts" do
          member do
            get :statuses
            patch :remove_admin
          end
        end
        get "/friends", to: "groups/accounts#friends"

        resource :removed_accounts, only: [:show, :create, :destroy], controller: "groups/removed_accounts"
        resource :pins, only: [:show], controller: "groups/pins"

        resource :join_requests, only: [:show], controller: "groups/requests"
        resource :scheduled_statuses, only: [:show, :update, :destroy], controller: "groups/scheduled_statuses"
        post "/scheduled_statuses/:scheduled_status_id/public", to: "groups/scheduled_statuses#public"

        post "/join_requests/respond", to: "groups/requests#respond_to_request"
        post "/invitations/respond", to: "groups/invitations#respond_to_invitation"

        resource :pending_statuses, only: [:show, :update], controller: "groups/pending_statuses"
        resource :reported_statuses, only: [:show, :create, :destroy], controller: "groups/reported_statuses"
        post "/reported_statuses/:status_id/approve", to: "groups/reported_statuses#destroy_status"
        resource :rules, only: [:show, :create, :update, :destroy], controller: "groups/rules"
        resource :settings, only: [:update], controller: "groups/settings"

        resource :member_questions, only: [:show, :create, :update, :destroy], controller: "groups/member_questions"
        resource :status_alerts, only: [:show, :destroy], controller: "groups/status_alerts"
        post "/status_alerts/approve", to: "groups/status_alerts#approve_request"
        resource :activity_logs, only: [:show, :update], controller: "groups/activity_logs"
        resources :invitations, only: [:index, :create, :destroy], controller: "groups/invitations"
        # resource :events, only: [:show], controller: 'groups/events'
        resources :albums, only: :index, controller: "groups/albums"
        resources :media_attachments, only: :index, controller: "groups/media_attachments"
      end

      resources :categories, only: [:index]
      resources :recruit_categories, only: [:index]
      resources :course_categories, only: [:index]
      resources :product_categories, only: [:index, :show, :update]
      resources :product_attributes, only: [:index, :show, :create, :update, :destroy] do
        member do
          post :custom_attribute_value
          patch :update_attribute_value
          delete :delete_attribute_value
        end
      end
      resources :watch_histories, only: [:index, :create, :destroy]
      resources :transactions, only: [:index, :create]
      post "account_donate" => "transactions#account_donate"
      post "page_donate" => "transactions#page_donate"
      post "payment_voucher" => "transactions#payment_voucher"
      resources :shippings, only: [:index, :show, :create, :update, :destroy]
      post "shipping_fee" => "shippings#shipping_fee"
      post "leadtime" => "shippings#leadtime"
      post "available_services" => "shippings#available_services"
      post "cancel_shipping" => "shippings#cancel_shipping"
      post "return_shipping" => "shippings#return_shipping"
      post "gen_token" => "shippings#gen_token"
      post "detail_shipping" => "shippings#detail_shipping"
      post "storing" => "shippings#storing"
      post "/update_order_status", to: "webhooks#receive"

      get "create_payment_url" => "payments#create_payment_url"
      get "vnpay_return" => "payments#vnpay_return"
      get "vnpay_ipn" => "payments#vnpay_ipn"
      get "create_vtcpay_url" => "payments#create_vtcpay_url"
      get "vtcpay_return" => "payments#vtcpay_return"
      post "vtcpay_return_post" => "payments#vtcpay_return_post"

      post "transfer" => "transactions#transfer"
      post "withdraw" => "transactions#withdraw"
      get "transaction_history" => "transactions#transaction_history"

      get "fetch-url/grab" => "fetch_url#grab"
      get "test2" => "fetch_url#test2"
      get "configs" => "configs#index"
      get "me" => "accounts#me"
      post "theme" => "accounts#theme"
      get "oauth-pt" => "accounts#oauth_pt"
      post "deactivation" => "accounts#deactivation"
      post "deletion" => "accounts#deletion"
      patch "response_family_relationship/:id" => "family_relationships#response_request"
      resources :family_relationships, only: [:index, :create, :update, :destroy]
      patch "response_account_relationship/:id" => "account_relationships#response_request"
      resources :account_relationships, only: [:create, :update, :destroy]
      get "account_general_infomation" => "accounts/general_information#show"
      patch "account_general_infomation" => "accounts/general_information#update"
      resources :social_categories, only: [:index]
      resources :status_background, only: [:index]
      get "status_background_color" => "status_background#background_color"
      resources :status_activity, only: [:index]
      get "status_activity/:id/list" => "status_activity#children"
      resources :places, only: [:index, :create, :update, :destroy]
      post "convert_to_page" => "places#convert_to_page"
      resources :provinces, only: [:index]
      resources :life_event_categories, only: [:index]

      resources :relationship_categories, only: [:index]
      resources :family_relationship_categories, only: [:index]

      # resources :comments, only: [:show]

      get "/search/page", to: "pages#search"
      resources :pages, :constraints => { :id => /.*/ } do
        member do
          get :popular_video
          post :link_group
          get :linked_groups
          delete :remove_linked_group
          get :statistics
        end
        resources :invitations, only: [:index, :create, :update, :destroy], controller: "pages/invitations"
        post "/invitations/invitations_respond", to: "pages/invitations#invitations_respond"

        resource :invitation_follows, only: [:show, :create, :destroy], controller: "pages/invitation_follows" do
          member do
            post :invitation_follows_respond
          end
        end

        resources :feedbacks, controller: "pages/feedbacks"

        resource :follows, only: [:show, :create], controller: "pages/follows"
        post "/unfollows", to: "pages/follows#unfollows"

        resource :likes, only: [:show, :create], controller: "pages/likes"
        post "/unlikes", to: "pages/likes#unlikes"

        resource :settings, only: [:show, :update], controller: "pages/settings"
        resource :setting_notifications, only: [:show, :update], controller: "pages/setting_notifications"
        resource :management_histories, only: [:show], controller: "pages/management_histories"
        resource :scheduled_statuses, only: [:show, :update, :destroy], controller: "pages/scheduled_statuses"
        post "/scheduled_statuses/:scheduled_status_id/public", to: "pages/scheduled_statuses#public"
        # resource :events, only: [:show], controller: 'pages/events'
        resources :albums, only: :index, controller: "pages/albums"
        resources :media_attachments, only: :index, controller: "pages/media_attachments"
        resources :accounts, only: [:index, :destroy, :update], controller: "pages/accounts"
        resources :blocks, only: [:index, :create], controller: "pages/blocks"
        delete "/blocks", to: "pages/blocks#destroy"
        resource :status_alerts, only: [:show, :destroy], controller: "pages/status_alerts"
        post "/status_alerts/approve", to: "pages/status_alerts#approve_request"
        resources :series, controller: "pages/series" do
          member do
            post :remove_status
          end
          member do
            post :add_status
          end
          member do
            post :reorder_status
          end
          member do
            get :statuses
          end
        end
        resource :pins, only: [:show], controller: "pages/pins"
        resources :statuses, only: [:index], controller: "pages/statuses"
      end
      resources :shop_malls, only: [:index]
      post "sync_page" => "pages#sync_page"
      resources :series, only: [:show] do
        post :follow
        post :unfollow
      end

      patch "lock_page", to: "pages#lock_page"
      patch "unlock_page", to: "pages#unlock_page"
      get "pages_validate_username", to: "pages#validate_username"
      get "validate_username", to: "accounts#validate_username"
      resources :events do
        post :share

        resource :invitation_hosts, only: [:show], controller: "events/invitation_hosts" do
          member do
            post :invitations_respond
          end
        end

        resource :invitations, only: [:show, :create, :destroy], controller: "events/invitations" do
          member do
            post :invitations_respond
          end
        end
        resource :accounts, only: [:show, :create, :update, :destroy], controller: "events/accounts"
        resource :hosts, only: [:show, :destroy], controller: "events/hosts"
        resources :media_attachments, only: :index, controller: "events/media_attachments"
      end

      resources :musics do
        resource :invitation_authors, only: [:show], controller: "musics/music_invitation_authors" do
          member do
            post :invitations_respond
          end
        end
      end
      resources :music_categories, only: [:show]
      resources :artists, only: [:index] do
        member do
          get :musics
          get :albums
          get :fans
        end
      end
      resources :music_histories, only: [:index, :create]
      get "album_histories" => "music_histories#album_histories"
      resources :music_categories, only: [:index, :show] do
        member do
          get :albums
        end
      end

      resources :playlists do
        member do
          get :musics
          post :add_music
          post :remove_music
        end
      end

      resources :songlists do
        member do
          get :musics
          post :add_music
          post :remove_music
        end
      end

      get "list_by_categories" => "musics#list_by_categories"
      get "top_albums" => "playlists#top_albums"
      get "created_albums" => "playlists#created_albums"
      get "top_musics" => "musics#top_musics"
      get "music_author_list" => "musics#music_author_list"
      get "uploaded_songs" => "musics#uploaded_songs"
      get "list_uploaded_songs" => "musics#list_uploaded_songs"
      delete "destroy_uploaded_songs" => "musics#destroy_uploaded_songs"
      get "latest_musics" => "musics#latest_musics"
      get "music_chart" => "musics#chart"
      get "list_albums" => "playlists#list_albums"
      get "new_release_albums" => "playlists#new_release_albums"
      resource :music_invitation_authors, only: [:show], controller: "music_invitation_authors"

      resource :gifts, only: [:show], controller: "gifts"
      resource :page_categories, only: [:show], controller: "page_categories"
      resource :frames, only: [:show], controller: "frames"

      get "birthdays/index" => "birthdays#index"
      get "birthdays/today" => "birthdays#today"
      get "birthdays/recent" => "birthdays#recent"
      get "birthdays/upcoming" => "birthdays#upcoming"

      resources :search_histories, only: [:index, :create, :destroy], controller: "search_histories"
      delete "/all_search_histories", to: "search_histories#destroy_all"
      delete "/all_watch_histories", to: "watch_histories#destroy_all"

      get "/stickers/categories", to: "stickers#categories"
      get "/stickers/trendings", to: "stickers#trendings"
      get "/stickers/search", to: "stickers#search"
      get "/stickers/packs", to: "stickers#packs"
      get "/stickers/packs/:id", to: "stickers#show_packs"
      get "/stickers/history_stickers", to: "stickers#history_stickers"

      get "/stickers/inventory", to: "stickers#inventory"
      get "/stickers/tag2stickers/emotion", to: "stickers#tag2stickers_emotion"
      get "/stickers/tag2stickers/emoji", to: "stickers#tag2stickers_emoji"
      get "/stickers/tags/keyword", to: "stickers#tags_keyword"

      resource :sync_users, only: [:create], controller: "sync_users"
      post "sync_media", to: "media#sync_media"
      post "sync_comment_attachment", to: "comment_attachments#sync_media"
      post "ended_livestream", to: "media#ended_livestream"
      post "ending_livestream", to: "media#ending_livestream"

      get "history_reactions", to: "history#history_reactions"
      get "history_profiles", to: "history#history_profiles"
      get "history_groups", to: "history#history_groups"
      resources :page_identity_verifications, only: [:create, :update, :show]
      resources :page_blood_donations, only: [:create]
      resources :device_tokens, only: [:create, :destroy]
    end

    namespace :v2 do
      resources :media, only: [:create]
      get "/search", to: "search#index", as: :search
      get "/search_mention", to: "search#search_mention"
      resources :suggestions, only: [:index]
    end

    namespace :web do
      resource :settings, only: [:update]
      resource :embed, only: [:create]
      resources :push_subscriptions, only: [:create] do
        member do
          put :update
        end
      end
    end
  end

  get "/web/(*any)", to: "home#index", as: :web

  get "/about", to: "about#show"
  get "/about/more", to: "about#more"
  get "/terms", to: "about#terms"

  match "/", via: [:post, :put, :patch, :delete], to: "application#raise_not_found", format: false
  match "*unmatched_route", via: :all, to: "application#raise_not_found", format: false
end
