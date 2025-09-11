# frozen_string_literal: true

class Api::V1::AccountsController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:accounts' }, except: [:create, :follow, :unfollow, :remove_from_followers, :block, :unblock, :mute, :unmute]
  before_action -> { doorkeeper_authorize! :follow, :'write:follows' }, only: [:follow, :unfollow, :remove_from_followers]
  before_action -> { doorkeeper_authorize! :follow, :'write:mutes' }, only: [:mute, :unmute]
  before_action -> { doorkeeper_authorize! :follow, :'write:blocks' }, only: [:block, :unblock]
  before_action -> { doorkeeper_authorize! :write, :'write:accounts' }, only: [:create]

  before_action :validate_user!, only: [:me]
  before_action :require_user!, except: [:show, :create, :me]
  before_action :set_account, except: [:create, :me, :theme, :validate_username, :suspend, :unsuspend, :deactivation, :deletion, :oauth_pt]
  before_action :check_enabled_registrations, only: [:create]
  after_action :activation_account, only: [:me]

  skip_before_action :require_authenticated_user!, only: :create

  override_rate_limit_headers :follow, family: :follows

  END_POINT_PT = ENV['END_POINT_PT']
  CLIENT_ID_PT = ENV['CLIENT_ID_PT']
  CLIENT_SECRET_PT = ENV['CLIENT_SECRET_PT']
  USERNAME_PT = ENV['USERNAME_PT']
  PASSWORD_PT = ENV['PASSWORD_PT']

  def show
    authorize @account, :show?
    # raise Mastodon::ValidationError, "Tài khoản #{@account.id} đã khóa" if @account.locked?
    # raise Mastodon::ValidationError, "Tài khoản #{@account.id} đã bị khóa" unless @account.suspended_at.nil?
    EntityProducer.call({ account: current_account.id, entity_id: @account[:id], entity_type: 'user', action: 'watch' }) if @account.push_gorse?
    render json: @account, serializer: REST::RelationshipCurrentAccountSerializer, relationships: relationships
  end

  def create
    token    = AppSignUpService.new.call(doorkeeper_token.application, request.remote_ip, account_params)
    response = Doorkeeper::OAuth::TokenResponse.new(token)

    headers.merge!(response.headers)

    self.response_body = Oj.dump(response.body)
    self.status        = response.status
  rescue ActiveRecord::RecordInvalid => e
    render json: ValidationErrorFormatter.new(e, 'account.username': :username, 'invite_request.text': :reason).as_json, status: :unprocessable_entity
  end

  def follow
    follow  = FollowService.new.call(current_user.account, @account, reblogs: params.key?(:reblogs) ? truthy_param?(:reblogs) : nil, notify: params.key?(:notify) ? truthy_param?(:notify) : true, with_rate_limit: true)
    options = @account.locked? || current_user.account.silenced? ? {} : { following_map: { @account.id => { reblogs: follow.show_reblogs?, notify: follow.notify? } }, requested_map: { @account.id => false } }
    render json: @account, serializer: REST::RelationshipSerializer, relationships: relationships(**options)
  end

  def friendship_requests
    if current_account[:id] == @account[:id]
      return render json: { error: 'Invalid' }, status: 422
    end
    friend_count = Friendship.where(account_id: current_account.id).count(:target_account_id)
    if friend_count >= 5000
      raise Mastodon::ValidationError, 'Tài khoản của bạn đã đạt tối đa số lượng 5000 bạn bè.'
    end
    if @account.locked?
      raise Mastodon::ValidationError, 'Tài khoản này đã khóa'
    end
    @request_friendship = FriendshipRequest.where(account: @current_account, target_account: @account, status: :pending).first

    if @request_friendship.nil?
      @request_friendship = FriendshipRequest.create!(account: current_account, target_account: @account, status: :pending)
      FollowService.new.call(current_account, @account, with_rate_limit: true, notify_follow: false, notify: true)
      # LocalNotificationWorker.perform_async(@account.id, @request_friendship.id, @request_friendship.class.name, :friendship_request)
      LocalNotificationProducer.call({ receiver_account_id: @account.id, activity_id: @request_friendship.id, activity_class_name: @request_friendship.class.name, type: :friendship_request })
      if @account.push_gorse?
        EntityProducer.call({ account: current_account.id, entity_id: @account[:id], entity_type: 'user', action: 'friendship_request' })
        EntityProducer.call({ account: current_account.id, entity_id: @account[:id], entity_type: 'user', action: 'read' })
        EntityProducer.call({ account: @account[:id], entity_id: current_account.id, entity_type: 'user', action: 'read' }) if current_account.push_gorse?
      end
    end

    UpdatePendingRoomWorker.perform_async(current_account.id, @account.id, doorkeeper_token.token)

    render json: @account, serializer: REST::RelationshipSerializer, relationships: relationships
  end

  def cancel_friendship_requests
    if current_account[:id] == @account[:id]
      return render json: { error: 'Invalid' }, status: 422
    end
    @request_friendship = FriendshipRequest.where(account: @current_account, target_account: @account, status: :pending).first
    @request_friendship&.destroy!
    render json: @account, serializer: REST::RelationshipSerializer, relationships: relationships
  end

  def unfriend
    ApplicationRecord.transaction do
      Friendship.find_by!(account: current_account, target_account: @account).destroy!
      Friendship.find_by!(account: @account, target_account: current_account).destroy!

      UnfollowService.new.call(current_account, @account)
      UnfollowService.new.call(@account, current_account)
      render json: @account, serializer: REST::RelationshipSerializer, relationships: relationships
    end
  end

  def approve_friendship
    ApplicationRecord.transaction do
      @request_friendship = FriendshipRequest.find_by!(account: @account, target_account: current_account, status: :pending)
      # LocalNotificationWorker.perform_async(@request_friendship.account_id, @request_friendship.id, @request_friendship.class.name, :accept_friendship_request)
      LocalNotificationProducer.call({ receiver_account_id: @request_friendship.account_id, activity_id: @request_friendship.id, activity_class_name: @request_friendship.class.name, type: :accept_friendship_request })
      Friendship.create(account: current_account, target_account: @account)
      Friendship.create(account: @account, target_account: current_account)
      FollowService.new.call(current_user.account, @account, reblogs: params.key?(:reblogs) ? truthy_param?(:reblogs) : nil, notify: params.key?(:notify) ? truthy_param?(:notify) : nil, with_rate_limit: true, notify_follow: false)
      FollowService.new.call(@account, current_user.account, reblogs: params.key?(:reblogs) ? truthy_param?(:reblogs) : nil, notify: params.key?(:notify) ? truthy_param?(:notify) : nil, with_rate_limit: true, notify_follow: false)

      @request_friendship.update(status: :approved)
      EntityProducer.call({ account: current_account.id, entity_id: @account[:id], entity_type: 'user', action: 'accept_friendship' }) if @account.push_gorse?
      render json: @account, serializer: REST::RelationshipSerializer, relationships: relationships
    end
  end

  def reject_friendship
    @request_friendship = FriendshipRequest.find_by!(account: @account, target_account: current_account, status: :pending).update(status: :rejected)
    render json: @account, serializer: REST::RelationshipSerializer, relationships: relationships
  end

  def block
    BlockService.new.call(current_user.account, @account)
    render json: @account, serializer: REST::RelationshipSerializer, relationships: relationships
  end

  def mute
    MuteService.new.call(current_user.account, @account, notifications: truthy_param?(:notifications), duration: params[:duration]&.to_i || 0)
    render json: @account, serializer: REST::RelationshipSerializer, relationships: relationships
  end

  def unfollow
    UnfollowService.new.call(current_user.account, @account)
    render json: @account, serializer: REST::RelationshipSerializer, relationships: relationships
  end

  def remove_from_followers
    RemoveFromFollowersService.new.call(current_user.account, @account)
    render json: @account, serializer: REST::RelationshipSerializer, relationships: relationships
  end

  def unblock
    UnblockService.new.call(current_user.account, @account)
    render json: @account, serializer: REST::RelationshipSerializer, relationships: relationships
  end

  def unmute
    UnmuteService.new.call(current_user.account, @account)
    render json: @account, serializer: REST::RelationshipSerializer, relationships: relationships
  end

  def me
    render json: current_account, serializer: REST::CurrentAccountSerializer
  end

  def oauth_pt
    cache_key = 'response_token_pt'
    cached_response = Rails.cache.read(cache_key)
    if cached_response.nil?
      url = "#{END_POINT_PT}/api/v1/users/token"
      payload = {
        client_id: CLIENT_ID_PT,
        client_secret: CLIENT_SECRET_PT,
        response_type: 'code',
        grant_type: 'password',
        scope: 'upload',
        username: USERNAME_PT,
        password: PASSWORD_PT,
      }
      response = HTTP.headers('Content-Type' => 'application/x-www-form-urlencoded', 'Accept' => 'application/json').post(url, form: payload)

      Rails.cache.write(cache_key, response.parse, expires_in: 8.hours)
      render json: response.parse
    else
      render json: cached_response
    end
  end

  def theme
    current_account.update!(theme: params[:theme])
    render_empty_success
  end

  def validate_username
    if params[:username].nil?
      raise Mastodon::ValidationError, 'Tên người dùng không được để trống'
    end

    unless params[:username].match?(/\A#{Account::USERNAME_RE}\z/i)
      raise Mastodon::ValidationError, 'Tên người dùng không hợp lệ'
    end
    @user = Account.find_by(username: params[:username])
    if @user
      raise Mastodon::ValidationError, 'Tên người dùng đã tồn tại'
    end
    render_empty_success
  end

  def suspend
    current_account.suspend!
    render_empty_success
  end

  def deactivation
    current_account.update!(locked: true)
    if params[:deactivation_days].present?
      deactivation_days = Time.zone.now + params[:deactivation_days].to_i.days
      ActivationAccountWorker.perform_at(deactivation_days, current_account.id)
    end
    LockAccountWorker.perform_async(current_account.id)
    UserRedisSearch.remove_status_by_entity(current_account)
    RemoveGorseStatusProducer.call({ entity_id: current_account.id.to_s, entity_type: Account })
    render json: current_account, serializer: REST::AccountSerializer
  end

  def deletion
    AccountDeletionWorker.perform_async(current_account.id, reserve_username: false, skip_activitypub: true)
    render_empty_success
  end

  private

  def set_account
    @account = Account.where(id: params[:id]).or(Account.where(username: params[:id])).first!
    raise ActiveRecord::RecordNotFound if @account.blocking?(current_account) || current_account.blocking?(@account)
  end

  def relationships(**options)
    AccountRelationshipsPresenter.new([@account.id], current_user.account_id, **options)
  end

  def account_params
    params.permit(:username, :email, :password, :agreement, :locale, :reason)
  end

  def check_enabled_registrations
    forbidden if single_user_mode? || !allowed_registrations?
  end

  def allowed_registrations?
    Setting.registrations_mode != 'none'
  end

  def activation_account
    if current_account.locked?
      ActiveRecord::Base.connected_to(role: :writing) do
        current_account.update!(locked: false)
        scheduled_jobs = Sidekiq::ScheduledSet.new
        scheduled_jobs.each do |job|
          if job.klass == 'ActivationAccountWorker' && job.args[1] == current_account.id
            job.delete
          end
        end
      end
    end
  end
end
