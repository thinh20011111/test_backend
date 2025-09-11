# frozen_string_literal: true

class Api::V1::TransactionsController < Api::BaseController
  skip_before_action :require_authenticated_user!
  # include RoutingHelper

  def index
    account_balance = AccountBalance.where(account_id: current_account.id).first_or_create!
    render json: account_balance
  end

  def create
    account_balance = AccountBalance.where(account_id: current_account.id).first_or_create!
    target_account = Account.find(params[:target_account_id])
    target_account_balance = AccountBalance.where(account_id: target_account.id).first_or_create!

    account_balance.with_lock do
      if account_balance.balance < params[:amount].to_i
        raise Mastodon::ValidationError, 'Không đủ tiền'
      end
      account_balance.balance -= params[:amount].to_i
      account_balance.save!

      target_account_balance.with_lock do
        target_account_balance.balance += params[:amount].to_i
        target_account_balance.save!
      end
      @transaction = Transaction.create!(transaction_params.merge(account: current_account))
    end
    render json: @transaction, serializer: REST::TransactionSerializer, account_balance: account_balance
  end

  def account_donate
    raise Mastodon::ValidationError, 'Không thể tự ủng hộ chính mình' if params[:target_account_id] == current_account.id
    raise Mastodon::ValidationError, 'Status không hợp lệ' unless account_donate_params[:entity_id].present?
    raise Mastodon::ValidationError, 'Số coin không vượt quá 5000' if account_donate_params[:ecoin_amount].to_i > 5000
    raise Mastodon::ValidationError, 'Số coin phải lớn hơn 0' if account_donate_params[:ecoin_amount].to_i <= 0
    account_balance = AccountBalance.where(account_id: current_account.id).first_or_create!
    target_account = Account.find(params[:target_account_id])
    entity = Status.find_by!(account_id: target_account.id, id: account_donate_params[:entity_id])
    source_transaction = entity.in_reply_to_id.nil? ? :donate_post : :donate_comment
    # unless target_account.earn_money?
    #   raise Mastodon::ValidationError, 'Tài khoản chưa bật kiếm tiền'
    # end

    process_transaction(target_account, account_donate_params.merge(entity_type: 'Status'), source_transaction)
    render json: @transaction, serializer: REST::TransactionSerializer, account_balance: account_balance
  end

  def page_donate
    raise Mastodon::ValidationError, 'Số coin không vượt quá 5000' if page_donate_params[:ecoin_amount].to_i > 5000
    raise Mastodon::ValidationError, 'Số coin phải lớn hơn 0' if page_donate_params[:ecoin_amount].to_i <= 0
    raise Mastodon::ValidationError, 'Entity type không đúng định dạng' unless %w(Status Music).include?(page_donate_params[:entity_type])

    account_balance = AccountBalance.where(account_id: current_account.id).first_or_create!
    page = Page.find(params[:page_id])
    raise Mastodon::ValidationError, 'Page chưa bật kiếm tiền' unless page.earn_money?
    source_transaction = :donate_page
    if page_donate_params[:entity_type] == 'Status'
      Status.find_by!(page_id: page.id, id: page_donate_params[:entity_id])
    elsif page_donate_params[:entity_type] == 'Music'
      Music.find_by!(page_owner_id: page.id, id: page_donate_params[:entity_id])
      source_transaction = :donate_music
    end

    raise Mastodon::ValidationError, 'Page chưa thiết lập chủ tài khoản' unless PageAccount.where(page_id: page.id, role: :owner).exists?

    target_account = Account.find(PageAccount.where(page_id: page.id, role: :owner).first&.account_id)

    process_transaction(target_account, page_donate_params.merge(target_account_id: target_account.id), source_transaction)
    render json: @transaction, serializer: REST::TransactionSerializer, account_balance: account_balance
  end

  def transaction
    account_balance = AccountBalance.where(account_id: current_account.id).first_or_create!

    account_balance.with_lock do
      account_balance.balance += params[:amount].to_i
      account_balance.save!
      @transaction = Transaction.create!(transfer_params.merge(account: current_account, target_account: current_account, source_transaction: :transfer))
    end
    render json: @transaction, serializer: REST::TransactionSerializer, account_balance: account_balance
  end

  def withdraw
    account_balance = AccountBalance.where(account_id: current_account.id).first_or_create!

    account_balance.with_lock do
      if account_balance.balance < params[:amount].to_i
        raise Mastodon::ValidationError, 'Không đủ tiền'
      end
      account_balance.balance -= params[:amount].to_i
      account_balance.save!

      @transaction = Transaction.create!(transfer_params.merge(account: current_account, target_account: current_account, source_transaction: :withdraw))
    end
    render json: @transaction, serializer: REST::TransactionSerializer
  end

  def transaction_history
    @history = Transaction.order(id: :desc)
                          .where(account_id: current_account.id)
                          .or(Transaction.where(target_account_id: current_account.id))
                          .where(status: :success)
                          .where.not(ecoin_amount: nil)
    if truthy_param?(:latest_30_days)
      @history = @history.merge(Transaction.where('created_at >= ?', 30.days.ago.beginning_of_day))
    end

    if params[:start_date].present?
      start_date = Date.parse(params[:start_date])
      @history = @history.merge(Transaction.where('created_at >= ?', start_date.beginning_of_day))
    end

    if params[:end_date].present?
      end_date = Date.parse(params[:end_date])
      @history = @history.merge(Transaction.where('created_at <= ?', end_date.end_of_day))
    end

    if params[:transaction_type].present?
      @history = if params[:transaction_type] == 'expense'
                   @history.where(account_id: current_account.id).where.not(source_transaction: :deposit)
                 else
                   @history.merge(Transaction.where(account_id: current_account.id, source_transaction: [:deposit]).or(Transaction.where(target_account_id: current_account.id).where.not(source_transaction: :deposit)))
                 end

    end
    count = @history.size
    @history = cache_collection(@history.page(params[:page]).per(limit_param(20)), Transaction)
    render json: @history, adapter: :json, each_serializer: REST::TransactionSerializer,
           root: 'data', meta: { total: count }
  end

  def payment_voucher
    url = URI.parse("#{ENV['END_POINT_MARKETPLACE']}/api/v1/vouchers/#{params[:voucher_id]}")
    token = doorkeeper_token.token
    response = HTTP.headers('Authorization' => 'Bearer ' + token).get(url)
    if response.code == 200
      amount = JSON.parse(response.body)['coin_price']
    else
      raise Mastodon::ValidationError, 'Có lỗi xảy ra, vui lòng thử lại sau.'
    end
    if amount.blank?
      raise Mastodon::ValidationError, 'Mã giảm giá không hợp lệ'
    end
    emso_user = User.find_by(partner_roll: 'EMSO')
    if emso_user.blank?
      raise Mastodon::ValidationError, 'Vui lòng cập nhật tài khoản EMSO.'
    end
    target_account = AccountBalance.where(account_id: emso_user.account_id).first_or_create!
    account_balance = AccountBalance.where(account_id: current_account.id).first_or_create!
    account_balance.with_lock do
      if account_balance.balance < amount.to_i
        raise Mastodon::ValidationError, 'Bạn không đủ e-xu để đổi voucher này, vui lòng nạp thêm'
      end
      account_balance.balance -= amount.to_i
      account_balance.save!

      target_account.with_lock do
        target_account.balance += amount.to_i
        target_account.save!
      end
      @transaction = Transaction.create!(account_id: current_account.id,
                                         target_account_id: emso_user.account_id,
                                         source_transaction: :payment_voucher,
                                         amount: amount,
                                         status: :success,
                                         transaction_type: 'expense')
    end
    render json: @transaction
  end

  private

  def transaction_params
    params.permit(:target_account_id, :note, :amount)
  end

  def page_donate_params
    params.permit(:page_id, :note, :ecoin_amount, :entity_id, :entity_type)
  end

  def account_donate_params
    params.permit(:target_account_id, :note, :ecoin_amount, :entity_id)
  end

  def transfer_params
    params.permit(:note, :amount, :source_transaction_id)
  end

  def process_transaction(target_account, process_params, source_transaction)
    account_balance = AccountBalance.where(account_id: current_account.id).first_or_create!
    target_account_balance = AccountBalance.where(account_id: target_account.id).first_or_create!
    account_balance.with_lock do
      if account_balance.balance < process_params[:ecoin_amount].to_i
        raise Mastodon::ValidationError, 'Không đủ tiền'
      end
      account_balance.balance -= process_params[:ecoin_amount].to_i
      account_balance.save!

      target_account_balance.with_lock do
        target_account_balance.balance += process_params[:ecoin_amount].to_i
        target_account_balance.save!
      end
      @transaction = Transaction.create!(process_params.merge(status: 'success',
                                                              account: current_account,
                                                              source_transaction: source_transaction,
                                                              transaction_type: 'expense'))
      notification_type = :donate
      # if @transaction.entity_type == 'Music'
      #   notification_type = 'music_donate'
      # elsif @transaction.entity_type == 'Status'
      #   notification_type = 'status_donate'
      # elsif @transaction.entity_type == 'Project'
      #   notification_type = 'project_donate'
      # end
      NotifyService.new.call(target_account, notification_type, @transaction)
      # LocalNotificationWorker.perform_async(target_account, @transaction.id, @transaction.class.name, notification_type)
    end
  end
end
