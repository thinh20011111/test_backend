# frozen_string_literal: true

class Api::V1::BirthdaysController < Api::BaseController
  before_action :set_account

  def index
    @account = list_accounts
    render json: @account, serializer: REST::GroupBirthMonthSerializer
  end

  def today
    @accounts = today_birthday_accounts
    render json: @accounts, serializer: REST::BirthMonthSerializer,
           account_relationships: AccountRelationshipsPresenter.new(@accounts.pluck(:id), current_account.id)
  end

  def recent
    @accounts = recent_birthday_accounts
    render json: @accounts, serializer: REST::BirthMonthSerializer,
           account_relationships: AccountRelationshipsPresenter.new(@accounts.pluck(:id), current_account.id)
  end

  def upcoming
    @accounts = upcoming_birthday_accounts
    render json: @accounts, serializer: REST::BirthMonthSerializer,
           account_relationships: AccountRelationshipsPresenter.new(@accounts.pluck(:id), current_account.id)
  end

  private

  def set_account
    @account = current_account
  end

  def list_accounts
    Account.includes(account_general_information: :account_display_fields).where(account_display_fields: { field: %w(birth_date birth_month), visibility: :public })
           .includes(:account_general_information, :avatar_media, :avatar_status).references(:account_general_information)
           .merge(AccountGeneralInformation.order_by_months)
           .where(id: current_account.friendships.pluck(:account_id))
           .select('accounts.id, accounts.username, accounts.display_name, accounts.avatar_id, account_general_informations.birth_date, account_general_informations.birth_month, account_general_informations.birth_year')
           .where.not(account_general_informations: { birth_month: nil? })
           .group_by { |account| account&.birth_month }
  end

  def load_accounts
    @load_accounts = Account.includes(account_general_information: :account_display_fields).where(account_display_fields: { field: %w(birth_date birth_month), visibility: :public })
                            .includes(:account_general_information, :avatar_media, :avatar_status, :account_stat).references(:account_general_information)
                            .merge(AccountGeneralInformation.order_by_months)
                            .where(id: current_account.friendships.pluck(:account_id))
                            .select('accounts.id, accounts.username, accounts.display_name, accounts.avatar_id, account_general_informations.birth_date,
                              account_general_informations.birth_month, account_general_informations.birth_year, account_stats.followers_count')
  end

  def today_birthday_accounts
    date = Time.now.utc.day
    month = Time.now.utc.month
    load_accounts.merge(Account.includes(:account_general_information)
    .where(account_general_informations: { birth_date: date, birth_month: month }))
  end

  def recent_birthday_accounts
    date = Time.now.utc.day
    month = Time.now.utc.month
    prev_month = Time.now.utc.prev_month.month
    end_of_prev_month = Time.now.utc.prev_month.end_of_month.day

    @recent = if date - 3 >= 1
                load_accounts.merge(Account.includes(:account_general_information)
                             .where(account_general_informations: { birth_month: month })
                             .where(AccountGeneralInformation.arel_table[:birth_date].lt(date))
                             .where(AccountGeneralInformation.arel_table[:birth_date].gteq(date - 3)))
              else
                load_accounts.merge(Account.includes(:account_general_information)
                             .where(AccountGeneralInformation.arel_table[:birth_month].eq(month), AccountGeneralInformation.arel_table[:birth_date].lt(date)))
                             .or(load_accounts.merge(Account.includes(:account_general_information)
                             .where(AccountGeneralInformation.arel_table[:birth_month].eq(prev_month), AccountGeneralInformation.arel_table[:birth_date].gt((date - 3) % end_of_prev_month))))
              end
  end

  def upcoming_birthday_accounts
    date = Time.now.utc.day
    month = Time.now.utc.month
    next_month = Time.now.utc.next_month.month
    end_of_month = Time.now.utc.end_of_month.day
    end_of_next_month = Time.now.utc.next_month.end_of_month.day

    @upcoming = if date + 7 <= end_of_month
                  load_accounts.merge(Account.includes(:account_general_information)
                               .where(account_general_informations: { birth_month: month })
                               .where(AccountGeneralInformation.arel_table[:birth_date].gt(date))
                               .where(AccountGeneralInformation.arel_table[:birth_date].lteq(date + 7)))
                else
                  load_accounts.merge(Account.includes(:account_general_information)
                               .where(AccountGeneralInformation.arel_table[:birth_month].eq(next_month))
                               .where(AccountGeneralInformation.arel_table[:birth_date].lteq((date + 7) % end_of_next_month)))
                               .or(load_accounts.merge(Account.includes(:account_general_information)
                                                .where(account_general_informations: { birth_month: month })
                                                .where(AccountGeneralInformation.arel_table[:birth_date].gt(date))
                                                .where(AccountGeneralInformation.arel_table[:birth_date].lteq(end_of_month))))
                end
  end
end
